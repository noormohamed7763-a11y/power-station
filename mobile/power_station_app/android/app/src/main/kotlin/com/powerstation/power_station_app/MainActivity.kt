package com.powerstation.power_station_app

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothSocket
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.io.OutputStream
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME = "com.powerstation/thermal_printer"
        private const val REQUEST_BLUETOOTH_PERMISSIONS = 4102
        private const val CHUNK_SIZE_BYTES = 512
        private val SPP_UUID: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    }

    private val ioExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler: Handler = Handler(Looper.getMainLooper())

    @Volatile
    private var activeSocket: BluetoothSocket? = null

    @Volatile
    private var activeOutputStream: OutputStream? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "getPairedDevices" -> handleGetPairedDevices(result)
                    "connect" -> {
                        val address = call.argument<String>("address")
                        if (address.isNullOrBlank()) {
                            result.error("INVALID_ADDRESS", "عنوان الطابعة غير صالح.", null)
                        } else {
                            handleConnect(address, result)
                        }
                    }
                    "writeBytes" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null || bytes.isEmpty()) {
                            result.error("EMPTY_PAYLOAD", "لا توجد بيانات لإرسالها للطابعة.", null)
                        } else {
                            handleWriteBytes(bytes, result)
                        }
                    }
                    "disconnect" -> handleDisconnect(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun getBluetoothAdapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    private fun hasBluetoothConnectPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return true
        }
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.BLUETOOTH_CONNECT
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestBluetoothPermissionsIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.BLUETOOTH_CONNECT,
                    Manifest.permission.BLUETOOTH_SCAN
                ),
                REQUEST_BLUETOOTH_PERMISSIONS
            )
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleGetPairedDevices(result: MethodChannel.Result) {
        if (!hasBluetoothConnectPermission()) {
            requestBluetoothPermissionsIfNeeded()
            result.error(
                "BLUETOOTH_PERMISSION_DENIED",
                "يرجى منح صلاحية البلوتوث من إعدادات التطبيق أولاً.",
                null
            )
            return
        }

        val adapter = getBluetoothAdapter()
        if (adapter == null) {
            result.error("BLUETOOTH_UNAVAILABLE", "هذا الجهاز لا يدعم البلوتوث.", null)
            return
        }
        if (!adapter.isEnabled) {
            result.error("BLUETOOTH_DISABLED", "البلوتوث غير مفعل. يرجى تفعيله ثم المحاولة مجدداً.", null)
            return
        }

        ioExecutor.execute {
            try {
                val bondedDevices: Set<BluetoothDevice> = adapter.bondedDevices ?: emptySet()
                val mapped = bondedDevices.map { device ->
                    mapOf(
                        "name" to (device.name ?: device.address),
                        "address" to device.address
                    )
                }
                mainHandler.post { result.success(mapped) }
            } catch (ex: SecurityException) {
                mainHandler.post {
                    result.error(
                        "BLUETOOTH_PERMISSION_DENIED",
                        "يرجى منح صلاحية البلوتوث للوصول إلى الطابعات المقترنة.",
                        ex.message
                    )
                }
            } catch (ex: Exception) {
                mainHandler.post {
                    result.error(
                        "BLUETOOTH_SCAN_ERROR",
                        "تعذر قراءة قائمة الطابعات المقترنة.",
                        ex.message
                    )
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleConnect(address: String, result: MethodChannel.Result) {
        if (!hasBluetoothConnectPermission()) {
            requestBluetoothPermissionsIfNeeded()
            result.error(
                "BLUETOOTH_PERMISSION_DENIED",
                "يرجى منح صلاحية البلوتوث قبل الاتصال بالطابعة.",
                null
            )
            return
        }

        val adapter = getBluetoothAdapter()
        if (adapter == null || !adapter.isEnabled) {
            result.error("BLUETOOTH_DISABLED", "البلوتوث غير مفعل. يرجى تفعيله أولاً.", null)
            return
        }

        ioExecutor.execute {
            closeSocketQuietly()
            try {
                val device = adapter.getRemoteDevice(address)
                val socket = device.createRfcommSocketToServiceRecord(SPP_UUID)
                try {
                    adapter.cancelDiscovery()
                } catch (_: SecurityException) {
                    // Discovery cancel is optional when BLUETOOTH_SCAN is not granted
                }
                socket.connect()
                activeSocket = socket
                activeOutputStream = socket.outputStream
                mainHandler.post { result.success(null) }
            } catch (ex: IOException) {
                closeSocketQuietly()
                mainHandler.post {
                    result.error(
                        "PRINTER_UNREACHABLE",
                        "تعذر الاتصال بالطابعة الحرارية. تأكد من تشغيل الطابعة وقربها من الجهاز.",
                        ex.message
                    )
                }
            } catch (ex: IllegalArgumentException) {
                closeSocketQuietly()
                mainHandler.post {
                    result.error("INVALID_ADDRESS", "عنوان الطابعة الحرارية غير صالح.", ex.message)
                }
            }
        }
    }

    private fun handleWriteBytes(bytes: ByteArray, result: MethodChannel.Result) {
        ioExecutor.execute {
            val stream = activeOutputStream
            if (stream == null) {
                mainHandler.post {
                    result.error("PRINTER_NOT_CONNECTED", "الطابعة الحرارية غير متصلة حالياً.", null)
                }
                return@execute
            }

            try {
                var offset = 0
                while (offset < bytes.size) {
                    val length = minOf(CHUNK_SIZE_BYTES, bytes.size - offset)
                    stream.write(bytes, offset, length)
                    offset += length
                }
                stream.flush()
                mainHandler.post { result.success(null) }
            } catch (ex: IOException) {
                closeSocketQuietly()
                mainHandler.post {
                    result.error(
                        "PRINTER_WRITE_FAILED",
                        "انقطع الاتصال بالطابعة أثناء إرسال الإيصال. تم حفظ السند ويمكنك إعادة طباعته.",
                        ex.message
                    )
                }
            }
        }
    }

    private fun handleDisconnect(result: MethodChannel.Result) {
        ioExecutor.execute {
            closeSocketQuietly()
            mainHandler.post { result.success(null) }
        }
    }

    private fun closeSocketQuietly() {
        try {
            activeOutputStream?.close()
        } catch (_: IOException) {
        } finally {
            activeOutputStream = null
        }

        try {
            activeSocket?.close()
        } catch (_: IOException) {
        } finally {
            activeSocket = null
        }
    }

    override fun onDestroy() {
        closeSocketQuietly()
        ioExecutor.shutdownNow()
        super.onDestroy()
    }
}
