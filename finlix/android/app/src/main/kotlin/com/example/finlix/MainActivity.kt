package com.example.finlix

import android.annotation.SuppressLint
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Pasangan dari `lib/core/services/native_bridge.dart`. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "finlix/native").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "biometricAvailable" -> result.success(biometricAvailable())
                    "authenticate" -> authenticate(call, result)
                    "setPrivate" -> {
                        setPrivate(call.arguments == true)
                        result.success(null)
                    }
                    "updateWidget" -> {
                        FinlixWidget.save(this, call.arguments as? Map<*, *> ?: emptyMap<Any, Any>())
                        result.success(null)
                    }
                    "takeLaunchAction" -> result.success(takeAction(intent))
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val action = takeAction(intent)
        setIntent(intent)
        if (action != null) channel?.invokeMethod("action", action)
    }

    /** Aksi dari widget, sekali pakai. Diabaikan bila aplikasi dibuka lagi dari daftar aplikasi terakhir. */
    private fun takeAction(from: Intent?): String? {
        if (from == null) return null
        val action = from.getStringExtra(EXTRA_ACTION) ?: return null
        from.removeExtra(EXTRA_ACTION)
        val fromHistory = from.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        return if (fromHistory) null else action
    }

    /** Menyembunyikan isi aplikasi dari daftar aplikasi terakhir (Android 13+). */
    private fun setPrivate(value: Boolean) {
        if (Build.VERSION.SDK_INT >= 33) setRecentsScreenshotEnabled(!value)
    }

    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    private fun biometricAvailable(): Boolean = when {
        Build.VERSION.SDK_INT >= 30 ->
            getSystemService(BiometricManager::class.java)
                ?.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) ==
                BiometricManager.BIOMETRIC_SUCCESS
        Build.VERSION.SDK_INT == 29 ->
            getSystemService(BiometricManager::class.java)?.canAuthenticate() ==
                BiometricManager.BIOMETRIC_SUCCESS
        Build.VERSION.SDK_INT == 28 ->
            packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)
        else -> false
    }

    private fun authenticate(call: MethodCall, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 28) {
            result.success(false)
            return
        }
        var answered = false
        fun answer(ok: Boolean) {
            if (answered) return
            answered = true
            result.success(ok)
        }
        try {
            val builder = BiometricPrompt.Builder(this)
                .setTitle(call.argument<String>("title") ?: "FinLix")
                .setSubtitle(call.argument<String>("subtitle") ?: "")
                .setNegativeButton(call.argument<String>("cancel") ?: "PIN", mainExecutor) { _, _ ->
                    answer(false)
                }
            if (Build.VERSION.SDK_INT >= 30) {
                builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
            }
            builder.build().authenticate(
                CancellationSignal(),
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult?) {
                        answer(true)
                    }

                    override fun onAuthenticationError(code: Int, message: CharSequence?) {
                        answer(false)
                    }
                },
            )
        } catch (e: Exception) {
            answer(false)
        }
    }

    companion object {
        const val EXTRA_ACTION = "finlix_action"
    }
}
