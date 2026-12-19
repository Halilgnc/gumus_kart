package com.gumushane.gumushane_ulasim

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val KANAL_ADI = "com.gumushane.gumushane_ulasim/bildirim"
        private const val BILDIRIM_KANAL_ID = "gumus_bakiye_kanali"
        private const val IZIN_ISTEK_KODU = 2901
    }

    private var bekleyenId: Int? = null
    private var bekleyenBaslik: String? = null
    private var bekleyenMesaj: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, KANAL_ADI)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "izinIste" -> {
                        kanalOlustur()
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                            PackageManager.PERMISSION_GRANTED
                        ) {
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                IZIN_ISTEK_KODU,
                            )
                        }
                        result.success(true)
                    }

                    "bildirimGoster" -> {
                        val id = call.argument<Int>("id") ?: 2901
                        val baslik = call.argument<String>("baslik")
                            ?: "Gümüş Kart · Düşük Bakiye Uyarısı"
                        val mesaj = call.argument<String>("mesaj") ?: ""

                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                            PackageManager.PERMISSION_GRANTED
                        ) {
                            bekleyenId = id
                            bekleyenBaslik = baslik
                            bekleyenMesaj = mesaj
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                IZIN_ISTEK_KODU,
                            )
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        yerelBildirimGoster(id, baslik, mesaj)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == IZIN_ISTEK_KODU &&
            grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        ) {
            val baslik = bekleyenBaslik
            val mesaj = bekleyenMesaj
            val id = bekleyenId ?: 2901
            if (baslik != null && mesaj != null) {
                yerelBildirimGoster(id, baslik, mesaj)
            }
            bekleyenId = null
            bekleyenBaslik = null
            bekleyenMesaj = null
        }
    }

    private fun kanalOlustur() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val yonetici = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val mevcut = yonetici.getNotificationChannel(BILDIRIM_KANAL_ID)
            if (mevcut == null) {
                val kanal = NotificationChannel(
                    BILDIRIM_KANAL_ID,
                    "Bakiye Uyarıları",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Gümüş Kart bakiyesi 1 binişin altına düştüğünde uyarır."
                }
                yonetici.createNotificationChannel(kanal)
            }
        }
    }

    private fun yerelBildirimGoster(id: Int, baslik: String, mesaj: String) {
        kanalOlustur()
        val yonetici = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val acilisIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val bekleyenIntent = PendingIntent.getActivity(
            this,
            0,
            acilisIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        @Suppress("DEPRECATION")
        val olusturucu = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, BILDIRIM_KANAL_ID)
        } else {
            Notification.Builder(this)
        }

        olusturucu
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(baslik)
            .setContentText(mesaj)
            .setStyle(Notification.BigTextStyle().bigText(mesaj))
            .setAutoCancel(true)
            .setContentIntent(bekleyenIntent)
            .setDefaults(Notification.DEFAULT_ALL)

        yonetici.notify(id, olusturucu.build())
    }
}
