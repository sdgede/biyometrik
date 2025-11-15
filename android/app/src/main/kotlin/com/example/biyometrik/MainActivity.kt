package com.example.biyometrik

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.security.keystore.KeyPermanentlyInvalidatedException
import androidx.annotation.NonNull
import androidx.annotation.RequiresApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.util.Log
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import kotlin.concurrent.thread


class MainActivity: FlutterActivity() {
    private val CHANNEL = "biometric_channel"
    private val KEY_NAME = "MyBiometricKey"
    private val TAG = "BiometricAuth"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                thread {
                    try {
                        val response = when (call.method) {
                            "generateKey" -> generateKey()
                            "validateKey" -> validateKey()
                            else -> mapOf("success" to false, "error" to "MethodNotImplemented")
                        }
                        runOnUiThread { result.success(response) }
                    } catch (e: Exception) {
                        runOnUiThread {
                            result.error("ERROR", e.message, null)
                        }
                    }
                }
            }
    }

    private fun generateKey(): Map<String, Any?> {
        return try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                return mapOf("success" to false, "error" to "AndroidVersionTooOld")
            }

            val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
                init(
                    KeyGenParameterSpec.Builder(
                        KEY_NAME,
                        KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
                    )
                    .setBlockModes(KeyProperties.BLOCK_MODE_CBC)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_PKCS7)
                    .setUserAuthenticationRequired(true)
                    .setInvalidatedByBiometricEnrollment(true)
                    .build()
                )
                generateKey()
            }

            mapOf("success" to true)
        } catch (e: Exception) {
            Log.e(TAG, "Key generation failed", e)
            mapOf(
                "success" to false,
                "error" to e.javaClass.simpleName,
                "message" to e.message.orEmpty()
            )
        }
    }

    @RequiresApi(Build.VERSION_CODES.M)
    private fun validateKey(): Map<String, Any?> {
        return try {
            val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
            val secretKey = keyStore.getKey(KEY_NAME, null) as? SecretKey
                ?: return mapOf("success" to false, "error" to "KeyNotFound")

            val cipher = Cipher.getInstance(
                "${KeyProperties.KEY_ALGORITHM_AES}/" +
                "${KeyProperties.BLOCK_MODE_CBC}/" +
                KeyProperties.ENCRYPTION_PADDING_PKCS7
            )

            try {
                cipher.init(Cipher.ENCRYPT_MODE, secretKey)
            } catch (e: KeyPermanentlyInvalidatedException) {
                keyStore.deleteEntry(KEY_NAME) // clean invalid key
                return mapOf("success" to false, "error" to "KeyInvalidated")
            }

            mapOf("success" to true)
        } catch (e: Exception) {
            mapOf(
                "success" to false,
                "error" to e.javaClass.simpleName,
                "message" to e.message.orEmpty()
            )
        }
    }
}
