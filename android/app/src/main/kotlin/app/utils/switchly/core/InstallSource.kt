package app.utils.switchly.core

import android.content.Context
import android.os.Build
import app.utils.switchly.BuildConfig

/**
 * Resolves runtime installation source and build flavor so Play Store installations
 * can never be shown GitHub-only migration prompts.
 */
object InstallSource {
    private val playStorePackages = setOf(
        "com.android.vending",
        "com.google.android.feedback",
    )

    fun read(context: Context): Map<String, Any?> {
        val pm = context.packageManager
        val packageName = context.packageName

        var installingPackage: String? = null
        var initiatingPackage: String? = null
        var originatingPackage: String? = null

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val info = pm.getInstallSourceInfo(packageName)
                installingPackage = info.installingPackageName
                initiatingPackage = info.initiatingPackageName
                originatingPackage = info.originatingPackageName
            } else {
                @Suppress("DEPRECATION")
                installingPackage = pm.getInstallerPackageName(packageName)
            }
        } catch (_: Exception) {
            // Keep null package names if system query fails; flavor check still enforces gating.
        }

        val isPlayStoreInstaller = listOfNotNull(
            installingPackage,
            initiatingPackage,
            originatingPackage,
        ).any { it in playStorePackages }

        return mapOf(
            "flavor" to BuildConfig.FLAVOR,
            "installingPackage" to installingPackage,
            "initiatingPackage" to initiatingPackage,
            "isPlayStoreInstaller" to isPlayStoreInstaller,
        )
    }
}
