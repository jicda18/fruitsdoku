package dev.cruxys.fruitsdoku

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Cambia el icono de la app según la fruta elegida (SPEC 10). Cada fruta es un
// activity-alias del manifest y solo uno está habilitado.
class MainActivity : FlutterActivity() {
    private var pendingIcon: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.cruxys.fruitsdoku/icon")
            .setMethodCallHandler { call, result ->
                val name = call.arguments as? String
                if (call.method != "setIcon") {
                    result.notImplemented()
                } else if (name == null || name !in ICONS) {
                    result.error("unknown_icon", "Icono desconocido: $name", null)
                } else {
                    pendingIcon = name
                    result.success(null)
                }
            }
    }

    // Se aplica al salir: cambiar el icono con la app a la vista puede cerrarla.
    override fun onStop() {
        super.onStop()
        pendingIcon?.let(::applyIcon)
        pendingIcon = null
    }

    private fun applyIcon(name: String) {
        // Primero se habilita el nuevo, para que nunca falte un icono.
        setIconEnabled(name, true)
        for (other in ICONS) {
            if (other != name) setIconEnabled(other, false)
        }
    }

    private fun setIconEnabled(name: String, enabled: Boolean) {
        val component = ComponentName(packageName, "$PACKAGE.icon.$name")
        val current = when (packageManager.getComponentEnabledSetting(component)) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED -> false
            // Sin tocar: vale lo que dice el manifest.
            else -> name == DEFAULT_ICON
        }
        if (current == enabled) return
        packageManager.setComponentEnabledSetting(
            component,
            if (enabled) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            PackageManager.DONT_KILL_APP,
        )
    }

    private companion object {
        const val PACKAGE = "dev.cruxys.fruitsdoku"
        const val DEFAULT_ICON = "avocado"
        val ICONS = listOf(
            "avocado", "strawberry", "lemon", "cherry", "grape", "orange", "mango", "pineapple",
            "watermelon", "banana", "dragonfruit", "coconut", "apple", "kiwi", "peach", "pear",
        )
    }
}
