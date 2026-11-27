//! 高级数据（Zepp 账号自己的应用接口）网页登录：凭据解析与区域探测。
//!
//! 网页登录在 Flutter 侧完成（读 cookie / localStorage），这里只接收 name/value
//! 对，负责清洗、探测账号所属区域并交给 [`AuthManager`](crate::auth::AuthManager)
//! 保存。token 不写日志、不出现在错误信息里。

use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::auth::CREDENTIAL_MAX_UTF16_UNITS;
use crate::connectors::zepp::{validate_region_host, ZeppConnector};
use crate::models::{error::ZeppBridgeError, AuthInfo};

/// 从网页登录窗口收集到的一个 cookie / storage 条目。
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LoginCookie {
    pub name: String,
    pub value: String,
}

/// 从登录窗口解析出的高级数据凭据。token 只在这个结构里短暂存在。
#[derive(Clone, PartialEq, Eq)]
pub struct ExtractedLogin {
    pub user_id: String,
    pub app_token: String,
    pub region_hint: Option<String>,
}

impl std::fmt::Debug for ExtractedLogin {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("ExtractedLogin")
            .field("user_id", &self.user_id)
            .field(
                "app_token",
                &if self.app_token.is_empty() {
                    "<empty>"
                } else {
                    "<redacted>"
                },
            )
            .field("region_hint", &self.region_hint)
            .finish()
    }
}

/// 只接受 Zepp / Huami 的 HTTPS 登录页。
pub fn login_page_allowed(page_url: &str) -> bool {
    let Ok(url) = reqwest::Url::parse(page_url) else {
        return false;
    };
    if url.scheme() != "https" {
        return false;
    }
    let Some(host) = url.host_str() else {
        return false;
    };
    let host = host.to_ascii_lowercase();
    host == "zepp.com"
        || host.ends_with(".zepp.com")
        || host == "huami.com"
        || host.ends_with(".huami.com")
}

/// 从 cookie / Web Storage 的 name-value 对里解析凭据。
///
/// 优先 `userid` + `apptoken` 分开的形态，其次 `hm-user-login-info` 里的
/// `token_info` JSON。解析不出来时返回 `None`，调用方继续等用户登录。
pub fn parse_login_session(
    cookies: &[LoginCookie],
    storage: &[LoginCookie],
    page_url: &str,
) -> Option<ExtractedLogin> {
    if !login_page_allowed(page_url) {
        return None;
    }
    let pairs: Vec<(String, String)> = cookies
        .iter()
        .chain(storage.iter())
        .map(|pair| (pair.name.clone(), pair.value.clone()))
        .collect();
    parse_login_pairs(&pairs)
}

fn parse_login_pairs(cookies: &[(String, String)]) -> Option<ExtractedLogin> {
    if let (Some(user_id), Some(app_token)) = (
        cookie_value(cookies, &["userid", "user_id", "userId"])
            .and_then(|value| sanitize_user_id(&percent_decode(&value))),
        cookie_value(cookies, &["apptoken", "app_token", "app-token", "appToken"])
            .and_then(|value| sanitize_app_token(&percent_decode(&value))),
    ) {
        return Some(ExtractedLogin {
            user_id,
            app_token,
            region_hint: region_hint_from_pairs(cookies),
        });
    }

    if let Some(login_info) = cookie_value(cookies, &["hm-user-login-info", "hm_user_login_info"]) {
        if let Some(extracted) = extract_from_login_info(&login_info) {
            return Some(extracted);
        }
    }
    None
}

fn region_hint_from_pairs(pairs: &[(String, String)]) -> Option<String> {
    const HOST_KEYS: &[&str] = &[
        "wf_baseUrl",
        "cname",
        "domains",
        "region_host",
        "api_host",
        "domain",
        "host",
    ];
    for key in HOST_KEYS {
        if let Some(raw) = cookie_value(pairs, &[*key]) {
            let decoded = decode_possibly_encoded(&raw);
            if let Ok(host) = validate_region_host(&decoded) {
                return Some(host);
            }
            if let Ok(value) = serde_json::from_str::<Value>(&decoded) {
                if let Some(host) = extract_host_from_value(&value) {
                    return Some(host);
                }
            }
        }
    }
    cookie_value(pairs, &["region", "country_code", "country"])
        .map(|value| percent_decode(&value))
        .filter(|value| !value.trim().is_empty())
}

fn extract_from_login_info(raw: &str) -> Option<ExtractedLogin> {
    let decoded = decode_possibly_encoded(raw);
    let root: Value = serde_json::from_str(&decoded).ok()?;
    let token_info = match root.get("token_info") {
        Some(Value::String(inner)) => {
            serde_json::from_str::<Value>(&decode_possibly_encoded(inner)).ok()?
        }
        Some(Value::Object(map)) => Value::Object(map.clone()),
        None => root.clone(),
        _ => return None,
    };

    let user_id = json_string(&token_info, &["user_id", "userid", "userId"])
        .and_then(|value| sanitize_user_id(&value))?;
    let app_token = json_string(
        &token_info,
        &["app_token", "apptoken", "appToken", "app-token"],
    )
    .and_then(|value| sanitize_app_token(&value))?;
    let region_hint = json_string(
        &token_info,
        &["region", "region_host", "host", "domain", "api_host"],
    )
    .or_else(|| {
        json_string(
            &root,
            &["region", "region_host", "host", "domain", "api_host"],
        )
    })
    .or_else(|| extract_host_from_value(&root));

    Some(ExtractedLogin {
        user_id,
        app_token,
        region_hint,
    })
}

fn json_string(value: &Value, keys: &[&str]) -> Option<String> {
    let object = value.as_object()?;
    for key in keys {
        match object.get(*key) {
            Some(Value::String(text)) if !text.trim().is_empty() => {
                return Some(text.trim().to_string());
            }
            Some(Value::Number(number)) => return Some(number.to_string()),
            _ => {}
        }
    }
    None
}

fn extract_host_from_value(value: &Value) -> Option<String> {
    match value {
        Value::String(text) => validate_region_host(text).ok(),
        Value::Object(map) => map.values().find_map(extract_host_from_value),
        Value::Array(items) => items.iter().find_map(extract_host_from_value),
        _ => None,
    }
}

fn cookie_value(cookies: &[(String, String)], names: &[&str]) -> Option<String> {
    cookies.iter().find_map(|(name, value)| {
        names
            .iter()
            .any(|candidate| name.eq_ignore_ascii_case(candidate))
            .then(|| value.clone())
    })
}

fn decode_possibly_encoded(raw: &str) -> String {
    let first = percent_decode(raw.trim().trim_matches('"'));
    if first.contains('%') {
        percent_decode(&first)
    } else {
        first
    }
}

fn percent_decode(value: &str) -> String {
    let replaced = value.replace("%2C", ",").replace("%2c", ",");
    let bytes = replaced.as_bytes();
    let mut output = Vec::with_capacity(bytes.len());
    let mut index = 0;
    while index < bytes.len() {
        if bytes[index] == b'%' && index + 2 < bytes.len() {
            let high = (bytes[index + 1] as char).to_digit(16);
            let low = (bytes[index + 2] as char).to_digit(16);
            if let (Some(high), Some(low)) = (high, low) {
                output.push(((high << 4) | low) as u8);
                index += 3;
                continue;
            }
        }
        output.push(bytes[index]);
        index += 1;
    }
    String::from_utf8_lossy(&output).into_owned()
}

fn sanitize_user_id(value: &str) -> Option<String> {
    let value = value.trim();
    if value.is_empty()
        || value.len() > 256
        || !value
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_'))
    {
        None
    } else {
        Some(value.to_string())
    }
}

fn sanitize_app_token(value: &str) -> Option<String> {
    let value = value.trim();
    if value.is_empty()
        || value.chars().any(char::is_control)
        || value.encode_utf16().count() > CREDENTIAL_MAX_UTF16_UNITS
    {
        None
    } else {
        Some(value.to_string())
    }
}

/// 区域探测的结果强度。
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum RegionEvidence {
    /// 请求通了，但没有证据表明这个 host 认识本账号。
    Empty,
    /// 这个 host 按 user_id 返回了绑定的设备。
    Identified,
}

/// 最终选中的区域。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct RegionWinner {
    pub auth: AuthInfo,
    /// `identified` / `hinted` / `unconfirmed`。
    pub confidence: &'static str,
}

/// 与上游一致的区域候选（顺序即偏好）。
pub const REGION_HOST_ALLOWLIST: &[&str] = &[
    "https://api-mifit-cn.huami.com",
    "https://api-mifit-cn2.huami.com",
    "https://api-mifit-cn.zepp.com",
    "https://api-mifit-cn2.zepp.com",
    "https://api-mifit-cn3.zepp.com",
    "https://api-mifit.huami.com",
    "https://api-mifit.zepp.com",
    "https://api-mifit-us.huami.com",
    "https://api-mifit-us2.huami.com",
    "https://api-mifit-us3.zepp.com",
    "https://api-mifit-de.huami.com",
    "https://api-mifit-de2.huami.com",
    "https://api-mifit-de.zepp.com",
    "https://api-mifit-sg.huami.com",
    "https://api-mifit-sg2.huami.com",
    "https://api-mifit-in.huami.com",
    "https://api-mifit-ru.huami.com",
];

/// 把登录响应里的区域提示映射到白名单 host。
pub fn hosts_from_region_hint(hint: &str) -> Vec<String> {
    let trimmed = hint.trim();
    if trimmed.is_empty() {
        return Vec::new();
    }
    if let Ok(host) = validate_region_host(trimmed) {
        return vec![host];
    }
    let lowered = trimmed.to_ascii_lowercase();
    let token = lowered
        .rsplit(['/', '.', '-', '_'])
        .find(|part| {
            matches!(
                *part,
                "cn" | "cn2"
                    | "cn3"
                    | "us"
                    | "us2"
                    | "us3"
                    | "de"
                    | "de2"
                    | "sg"
                    | "sg2"
                    | "eu"
                    | "eu2"
                    | "in"
                    | "ru"
            )
        })
        .unwrap_or(lowered.as_str());
    REGION_HOST_ALLOWLIST
        .iter()
        .filter(|host| host.contains(&format!("-{token}.")))
        .map(|host| (*host).to_string())
        .collect()
}

/// 判断某个区域 host 是不是本账号的区域。
///
/// 用 `/users/{user_id}/devices`：路径里带着 user_id，所以「区域对但最近没数据」
/// 和「这个区域不认识这个用户」不会返回同一个东西。设备端点因非鉴权原因失败时，
/// 退回一次最近两小时的心率检查，只记弱证据。
pub async fn probe_region_evidence(auth: &AuthInfo) -> Result<RegionEvidence, ZeppBridgeError> {
    let connector = ZeppConnector::new(auth.clone())?;
    match connector.fetch_devices().await {
        Ok(payload) => Ok(if payload_has_devices(&payload) {
            RegionEvidence::Identified
        } else {
            RegionEvidence::Empty
        }),
        Err(error @ ZeppBridgeError::NeedsReauth(_)) => Err(error),
        Err(_) => {
            let now = chrono::Utc::now().timestamp();
            connector.fetch_heart_rate(now - 2 * 3600, now).await?;
            Ok(RegionEvidence::Empty)
        }
    }
}

/// 轻量判断设备响应里有没有真实设备条目。
fn payload_has_devices(value: &Value) -> bool {
    fn object_has_device(object: &serde_json::Map<String, Value>) -> bool {
        const KEYS: &[&str] = &[
            "deviceId",
            "device_id",
            "deviceSource",
            "device_source",
            "serial",
            "serialNumber",
            "sn",
            "mac",
        ];
        KEYS.iter().any(|key| {
            object
                .get(*key)
                .is_some_and(|value| !value.is_null() && value.as_str() != Some(""))
        })
    }
    match value {
        Value::Object(map) => object_has_device(map) || map.values().any(payload_has_devices),
        Value::Array(items) => items.iter().any(payload_has_devices),
        _ => false,
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ProbeFailure {
    Rejected,
    Transient,
    Other,
}

fn classify_probe_error(error: &ZeppBridgeError) -> ProbeFailure {
    match error {
        ZeppBridgeError::NeedsReauth(_) => ProbeFailure::Rejected,
        ZeppBridgeError::NetworkError(_) | ZeppBridgeError::RetryExhausted { .. } => {
            ProbeFailure::Transient
        }
        _ => ProbeFailure::Other,
    }
}

/// 登录失败的可展示错误（不含 token）。
#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct LoginProbeError {
    pub code: &'static str,
    pub message: String,
    pub retryable: bool,
}

impl LoginProbeError {
    pub fn rejected() -> Self {
        Self {
            code: "err.login.credentials_rejected",
            message: "Zepp 拒绝了这次登录凭据，请重新登录".into(),
            retryable: false,
        }
    }

    pub fn region_unreachable() -> Self {
        Self {
            code: "err.login.region_unreachable",
            message: "暂时无法连接 Zepp 区域服务，请检查网络后重试".into(),
            retryable: true,
        }
    }

    pub fn region_probe_failed() -> Self {
        Self {
            code: "err.login.region_probe_failed",
            message: "读到了凭据，但无法确认账号区域，请重新登录".into(),
            retryable: false,
        }
    }
}

/// 按「提示 host → 白名单」并发探测，返回最终区域。
pub async fn probe_region(
    user_id: &str,
    app_token: &str,
    hint: Option<&str>,
) -> Result<RegionWinner, LoginProbeError> {
    let mut hosts: Vec<String> = Vec::new();
    if let Some(hint) = hint {
        for host in hosts_from_region_hint(hint) {
            push_unique_host(&mut hosts, &host);
        }
    }
    let authoritative_count = hosts.len();
    for host in REGION_HOST_ALLOWLIST {
        push_unique_host(&mut hosts, host);
    }

    let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(45);
    let mut rejected = 0usize;
    let mut transient = 0usize;
    let mut identified: Option<AuthInfo> = None;
    let mut best_empty: Option<(usize, AuthInfo)> = None;
    let mut authoritative_answered = false;

    let mut set = tokio::task::JoinSet::new();
    for (rank, host) in hosts.iter().enumerate() {
        let auth = AuthInfo {
            app_token: app_token.to_string(),
            user_id: user_id.to_string(),
            region_host: host.clone(),
        };
        set.spawn(async move {
            let result = probe_region_evidence(&auth).await;
            (rank, auth, result)
        });
    }

    while !set.is_empty() {
        let remaining = deadline.saturating_duration_since(tokio::time::Instant::now());
        if remaining.is_zero() {
            transient += 1;
            break;
        }
        let Ok(joined) = tokio::time::timeout(remaining, set.join_next()).await else {
            transient += 1;
            break;
        };
        let Some(Ok((rank, auth, result))) = joined else {
            continue;
        };
        let authoritative = rank < authoritative_count;
        match result {
            Ok(RegionEvidence::Identified) => {
                identified = Some(auth);
                break;
            }
            Ok(RegionEvidence::Empty) => {
                if authoritative {
                    authoritative_answered = true;
                }
                if best_empty
                    .as_ref()
                    .is_none_or(|(current, _)| rank < *current)
                {
                    best_empty = Some((rank, auth));
                }
                // 提示 host 请求通了就足够可信，不再盲扫兜底列表。
                if authoritative {
                    break;
                }
            }
            Err(error) => match classify_probe_error(&error) {
                ProbeFailure::Rejected => rejected += 1,
                ProbeFailure::Transient => transient += 1,
                ProbeFailure::Other => {}
            },
        }
    }
    set.abort_all();

    if let Some(auth) = identified {
        return Ok(RegionWinner {
            auth,
            confidence: "identified",
        });
    }
    if let Some((rank, auth)) = best_empty {
        return Ok(RegionWinner {
            auth,
            confidence: if rank < authoritative_count || authoritative_answered {
                "hinted"
            } else {
                "unconfirmed"
            },
        });
    }
    if rejected > 0 {
        return Err(LoginProbeError::rejected());
    }
    if transient > 0 {
        return Err(LoginProbeError::region_unreachable());
    }
    Err(LoginProbeError::region_probe_failed())
}

fn push_unique_host(hosts: &mut Vec<String>, raw: &str) {
    if let Ok(host) = validate_region_host(raw) {
        if !hosts.iter().any(|existing| existing == &host) {
            hosts.push(host);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn pair(name: &str, value: &str) -> LoginCookie {
        LoginCookie {
            name: name.into(),
            value: value.into(),
        }
    }

    #[test]
    fn parses_split_userid_and_apptoken_cookies() {
        let login = parse_login_session(
            &[pair("userid", "1121"), pair("apptoken", "tok%2Fen")],
            &[],
            "https://watchface.zepp.com/",
        )
        .unwrap();
        assert_eq!(login.user_id, "1121");
        assert_eq!(login.app_token, "tok/en");
    }

    #[test]
    fn parses_bundled_login_info_and_region_hint() {
        let info = r#"{"token_info":{"user_id":"42","app_token":"abc","region":"cn2"}}"#;
        let login = parse_login_session(
            &[pair("hm-user-login-info", info)],
            &[],
            "https://watchface.zepp.com/",
        )
        .unwrap();
        assert_eq!(login.user_id, "42");
        assert_eq!(login.app_token, "abc");
        assert_eq!(login.region_hint.as_deref(), Some("cn2"));
    }

    #[test]
    fn refuses_pages_outside_zepp_and_huami() {
        assert!(parse_login_session(
            &[pair("userid", "1"), pair("apptoken", "x")],
            &[],
            "https://example.com/login"
        )
        .is_none());
        assert!(parse_login_session(
            &[pair("userid", "1"), pair("apptoken", "x")],
            &[],
            "http://watchface.zepp.com/"
        )
        .is_none());
    }

    #[test]
    fn region_hint_maps_to_allowlisted_hosts() {
        assert_eq!(
            hosts_from_region_hint("cn2").first().map(String::as_str),
            Some("https://api-mifit-cn2.huami.com")
        );
        assert_eq!(
            hosts_from_region_hint("https://api-mifit-sg2.huami.com")
                .first()
                .map(String::as_str),
            Some("https://api-mifit-sg2.huami.com")
        );
    }
}
