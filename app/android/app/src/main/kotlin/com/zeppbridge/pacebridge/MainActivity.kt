package com.zeppbridge.pacebridge

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin

class MainActivity : FlutterActivity() {
    companion object {
        init {
            // Flutter 的 Dart 插件注册可能早于 jni 插件被引用；
            // 这里提前触发 JniPlugin 的静态初始化，把 JavaVM 注入 libdartjni。
            runCatching { Class.forName("com.github.dart_lang.jni.JniPlugin") }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // path_provider / shared_preferences 在 Dart 侧直接通过 JNI 取 ApplicationContext，
        // 需要 jni_flutter 在 Dart 入口执行前完成注册。
        runCatching {
            flutterEngine.plugins.add(
                Class.forName("com.github.dart_lang.jni_flutter.JniFlutterPlugin")
                    .getDeclaredConstructor()
                    .newInstance() as FlutterPlugin,
            )
        }
    }
}
