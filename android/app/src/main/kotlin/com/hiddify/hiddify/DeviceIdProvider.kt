package com.hiddify.hiddify

import android.content.Context
import android.provider.Settings.Secure.ANDROID_ID
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry.Registrar

class DeviceIdProvider(private val registrar: Registrar) : MethodCallHandler {
  private const val CHANNEL = "com.hiddify.app/device_id"

  companion object {
    fun registerWith(registrar: Registrar) {
      val instance = DeviceIdProvider(registrar)
      val channel = MethodChannel(registrar.binaryMessenger, CHANNEL)
      channel.setMethodCallHandler(instance)
    }
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
    when (call.method) {
      "getAndroidId" -> {
        val context = registrar.applicationContext
        try {
          val androidId = ANDROID_ID.get(context)
          // ANDROID_ID can be null on some Android versions, fallback to uuid
          if (androidId != null && androidId.isNotEmpty()) {
            result.success(androidId)
          } else {
            result.success("unknown")
          }
        } catch (e: Exception) {
          result.error("device_id_error", "Failed to get Android ID", null)
        }
      }
      else -> result.notImplemented()
    }
  }
}