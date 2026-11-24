package com.powerstation.sms_gateway_app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SmsManager
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME = "com.powerstation/sms_gateway"
        private const val REQUEST_SMS_PERMISSIONS = 5104
        private const val SMS_SEND_TIMEOUT_MS = 30_000L
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "ensurePermissions" -> handleEnsurePermissions(result)
                    "getActiveSimSlots" -> handleGetActiveSimSlots(result)
                    "sendSms" -> {
                        val phone = call.argument<String>("phone")
                        val body = call.argument<String>("body")
                        val subId = call.argument<Int>("subscriptionId")
                        if (phone.isNullOrBlank() || body.isNullOrBlank()) {
                            result.success(
                                mapOf(
                                    "sent" to false,
                                    "error" to "رقم الهاتف أو نص الرسالة فارغ."
                                )
                            )
                        } else {
                            handleSendSms(phone, body, subId, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasRequiredPermissions(): Boolean {
        val hasSendSms = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.SEND_SMS
        ) == PackageManager.PERMISSION_GRANTED
        val hasPhoneState = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_PHONE_STATE
        ) == PackageManager.PERMISSION_GRANTED
        return hasSendSms && hasPhoneState
    }

    private fun handleEnsurePermissions(result: MethodChannel.Result) {
        if (hasRequiredPermissions()) {
            result.success(true)
            return
        }

        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(
                Manifest.permission.SEND_SMS,
                Manifest.permission.READ_PHONE_STATE
            ),
            REQUEST_SMS_PERMISSIONS
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_SMS_PERMISSIONS) {
            val savedResult = pendingPermissionResult
            pendingPermissionResult = null
            val allGranted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            savedResult?.success(allGranted)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleGetActiveSimSlots(result: MethodChannel.Result) {
        if (!hasRequiredPermissions()) {
            result.success(emptyList<Map<String, Any>>())
            return
        }

        try {
            val subManager =
                getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
            val infoList: List<SubscriptionInfo> =
                subManager?.activeSubscriptionInfoList?.sortedBy { it.simSlotIndex }
                    ?: emptyList()

            val mapped = infoList.map { info ->
                mapOf(
                    "slotIndex" to info.simSlotIndex,
                    "subscriptionId" to info.subscriptionId,
                    "carrierName" to (info.carrierName?.toString() ?: "SIM ${info.simSlotIndex + 1}")
                )
            }
            result.success(mapped)
        } catch (_: Exception) {
            result.success(emptyList<Map<String, Any>>())
        }
    }

    private fun resolveSmsManager(subscriptionId: Int?): SmsManager {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val base = getSystemService(SmsManager::class.java)
            return if (subscriptionId != null && subscriptionId >= 0) {
                base.createForSubscriptionId(subscriptionId)
            } else {
                base
            }
        }

        @Suppress("DEPRECATION")
        return if (subscriptionId != null && subscriptionId >= 0) {
            SmsManager.getSmsManagerForSubscriptionId(subscriptionId)
        } else {
            SmsManager.getDefault()
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleSendSms(
        phone: String,
        body: String,
        subscriptionId: Int?,
        result: MethodChannel.Result
    ) {
        if (!hasRequiredPermissions()) {
            result.success(
                mapOf(
                    "sent" to false,
                    "error" to "صلاحية إرسال الرسائل (SEND_SMS) غير ممنوحة."
                )
            )
            return
        }

        try {
            val smsManager = resolveSmsManager(subscriptionId)
            val parts: ArrayList<String> = smsManager.divideMessage(body)
            val totalParts = parts.size.coerceAtLeast(1)
            val actionName = "com.powerstation.SMS_SENT_${UUID.randomUUID()}"

            val completed = AtomicBoolean(false)
            val remainingParts = AtomicInteger(totalParts)
            var firstError: String? = null

            lateinit var receiver: BroadcastReceiver

            val finishOnce: (Boolean, String?) -> Unit = { ok, err ->
                if (completed.compareAndSet(false, true)) {
                    try {
                        unregisterReceiver(receiver)
                    } catch (_: IllegalArgumentException) {
                    }
                    mainHandler.post {
                        result.success(
                            mapOf(
                                "sent" to ok,
                                "error" to err
                            )
                        )
                    }
                }
            }

            receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (resultCode != Activity.RESULT_OK && firstError == null) {
                        firstError = translateSmsResultCode(resultCode)
                    }
                    if (remainingParts.decrementAndGet() <= 0) {
                        val err = firstError
                        finishOnce(err == null, err)
                    }
                }
            }

            ContextCompat.registerReceiver(
                this,
                receiver,
                IntentFilter(actionName),
                ContextCompat.RECEIVER_NOT_EXPORTED
            )

            mainHandler.postDelayed(
                { finishOnce(false, "انتهت مهلة انتظار تأكيد الشبكة لإرسال الرسالة (30 ثانية).") },
                SMS_SEND_TIMEOUT_MS
            )

            val sentIntents = ArrayList<PendingIntent>(totalParts)
            for (index in 0 until totalParts) {
                val partIntent = Intent(actionName).apply {
                    setPackage(packageName)
                    putExtra("partIndex", index)
                }
                val piFlags = PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE
                sentIntents.add(
                    PendingIntent.getBroadcast(
                        this,
                        index,
                        partIntent,
                        piFlags
                    )
                )
            }

            smsManager.sendMultipartTextMessage(
                phone,
                null,
                parts,
                sentIntents,
                null
            )
        } catch (ex: Exception) {
            result.success(
                mapOf(
                    "sent" to false,
                    "error" to "تعذر إرسال الرسالة عبر الشريحة: ${ex.localizedMessage ?: "خطأ غير معروف"}"
                )
            )
        }
    }

    private fun translateSmsResultCode(code: Int): String = when (code) {
        SmsManager.RESULT_ERROR_GENERIC_FAILURE ->
            "فشل إرسال الرسالة (يرجى التحقق من رصيد الباقة أو صلاحية الرقم)."
        SmsManager.RESULT_ERROR_NO_SERVICE ->
            "لا توجد تغطية شبكة الجوال حالياً على الشريحة المحددة."
        SmsManager.RESULT_ERROR_RADIO_OFF ->
            "وضع الطيران مفعل أو شريحة الاتصال متوقفة."
        SmsManager.RESULT_ERROR_LIMIT_EXCEEDED ->
            "تم تجاوز حد إرسال الرسائل المسموح من نظام أندرويد."
        else -> "فشل إرسال الرسالة من الشبكة (رمز الخطأ: $code)."
    }
}
