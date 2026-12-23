package com.follow.clash.plugins

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Harmony x FlClash 荣耀 MagicOS 专属原生桥接插件：
 * - 5 套低饱和主题色动态桌面图标切换（<activity-alias> + DONT_KILL_APP）
 * - 荣耀 MagicOS 多版本自启动 / 后台活动管理页一键跳转
 * - 忽略电池优化状态查询与弹窗请求
 */
class HarmonyHonorPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var context: Context
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getIconPreset" -> {
                val id = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .getString(KEY_ICON_PRESET, DEFAULT_PRESET) ?: DEFAULT_PRESET
                result.success(id)
            }
            "switchIcon" -> {
                val presetId = call.argument<String>("presetId") ?: DEFAULT_PRESET
                val ok = applyIconPreset(presetId)
                result.success(ok)
            }
            "isHonorDevice" -> {
                val brand = Build.BRAND.lowercase()
                val manufacturer = Build.MANUFACTURER.lowercase()
                result.success(brand.contains("honor") || manufacturer.contains("honor"))
            }
            "isIgnoringBatteryOptimizations" -> {
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                val ignoring = pm?.isIgnoringBatteryOptimizations(context.packageName) ?: false
                result.success(ignoring)
            }
            "openAutoStartSettings" -> {
                result.success(openAutoStartSettings())
            }
            "requestIgnoreBatteryOptimization" -> {
                result.success(requestIgnoreBatteryOptimization())
            }
            else -> result.notImplemented()
        }
    }

    private fun applyIconPreset(presetId: String): Boolean {
        val targetAlias = ICON_ALIASES[presetId] ?: ICON_ALIASES[DEFAULT_PRESET]!!
        return try {
            val pm = context.packageManager
            ICON_ALIASES.values.forEach { aliasClass ->
                val component = ComponentName(context.packageName, aliasClass)
                val newState = if (aliasClass == targetAlias) {
                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                } else {
                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                }
                if (pm.getComponentEnabledSetting(component) != newState) {
                    pm.setComponentEnabledSetting(
                        component,
                        newState,
                        PackageManager.DONT_KILL_APP
                    )
                }
            }
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_ICON_PRESET, if (ICON_ALIASES.containsKey(presetId)) presetId else DEFAULT_PRESET)
                .apply()
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openAutoStartSettings(): Boolean {
        val candidates = listOf(
            Intent().setComponent(
                ComponentName(
                    "com.hihonor.systemmanager",
                    "com.hihonor.systemmanager.appcontrol.activity.StartupAppControlActivity"
                )
            ),
            Intent().setComponent(
                ComponentName(
                    "com.hihonor.systemmanager",
                    "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                )
            ),
            Intent().setComponent(
                ComponentName(
                    "com.hihonor.systemmanager",
                    "com.hihonor.systemmanager.optimize.process.ProtectActivity"
                )
            ),
            Intent().setComponent(
                ComponentName(
                    "com.huawei.systemmanager",
                    "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity"
                )
            ),
            Intent().setComponent(
                ComponentName(
                    "com.huawei.systemmanager",
                    "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                )
            ),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).setData(
                Uri.parse("package:${context.packageName}")
            )
        )
        for (intent in candidates) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                context.startActivity(intent)
                return true
            } catch (_: Exception) {
                // 继续尝试下一个兼容入口
            }
        }
        return false
    }

    private fun requestIgnoreBatteryOptimization(): Boolean {
        val direct = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = Uri.parse("package:${context.packageName}")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            context.startActivity(direct)
            true
        } catch (_: Exception) {
            try {
                val fallback = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(fallback)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    companion object {
        private const val CHANNEL_NAME = "com.harmony.proxy/honor"
        private const val PREFS_NAME = "harmony_honor_prefs"
        private const val KEY_ICON_PRESET = "icon_preset_id"
        private const val DEFAULT_PRESET = "apricot_pink"

        private val ICON_ALIASES = linkedMapOf(
            "apricot_pink" to "com.follow.clash.alias.ApricotPink",
            "mist_blue" to "com.follow.clash.alias.MistBlue",
            "sage_green" to "com.follow.clash.alias.SageGreen",
            "lavender_gray" to "com.follow.clash.alias.LavenderGray",
            "warm_sand" to "com.follow.clash.alias.WarmSand"
        )
    }
}
