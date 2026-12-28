package org.leoli.plugin.upgrade_util

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build

/**
 * Package names, URI schemes, and installation checks for major Android app markets.
 *
 * On Android 11 (API 30) and later, package visibility restrictions require
 * the packages below to be declared with `<queries>` in AndroidManifest.xml.
 * Otherwise, these installation checks cannot detect them.
 */
object AppMarkets {
    /** Huawei AppGallery. */
    const val HUAWEI_PACKAGE_NAME = "com.huawei.appmarket"

    /** Xiaomi GetApp, including the versions used by Redmi and POCO devices. */
    const val XIAOMI_PACKAGE_NAME = "com.xiaomi.market"

    /** OPPO App Market package used on Android 9 and later, including realme and OnePlus devices. */
    const val OPPO_PACKAGE_NAME = "com.heytap.market"

    /** Legacy OPPO App Market package name used before Android 9. */
    const val OPPO_LEGACY_PACKAGE_NAME = "com.oppo.market"

    /** vivo App Store, including iQOO devices. */
    const val VIVO_PACKAGE_NAME = "com.bbk.appstore"

    /** Honor App Market for devices released after Honor became independent. */
    const val HONOR_PACKAGE_NAME = "com.hihonor.appmarket"

    /** Samsung Galaxy Store. */
    const val SAMSUNG_PACKAGE_NAME = "com.sec.android.app.samsungapps"

    /** Meizu App Store. */
    const val MEIZU_PACKAGE_NAME = "com.meizu.mstore"

    /** Market packages in priority order. When multiple markets are installed, the first match is used. */
    val allMarketPackages: List<String> = listOf(
        HUAWEI_PACKAGE_NAME,
        HONOR_PACKAGE_NAME,
        XIAOMI_PACKAGE_NAME,
        OPPO_PACKAGE_NAME,
        OPPO_LEGACY_PACKAGE_NAME,
        VIVO_PACKAGE_NAME,
        MEIZU_PACKAGE_NAME,
        SAMSUNG_PACKAGE_NAME,
    )

    /** Markets that must be launched with `startActivityForResult`; OPPO markets otherwise silently reject implicit launches. */
    val startForResultPackages: Set<String> = setOf(OPPO_PACKAGE_NAME, OPPO_LEGACY_PACKAGE_NAME)

    /** Minimum Honor App Market versionCode that supports the `market://comment` review URI. */
    private const val HONOR_COMMENT_MIN_VERSION_CODE = 160036301L

    /** Generic detail-page URI template used when no vendor-specific scheme is available; `%s` is the package placeholder. */
    private const val GENERIC_DETAIL_LINK_TEMPLATE = "market://details?id=%s"

    /** Review deep link shared by OPPO markets; `%s` is the package placeholder. */
    private const val OPPO_REVIEW_LINK_TEMPLATE = "oaps://mk/developer/comment?pkg=%s"

    /**
     * Builds a detail-page link for [targetPackage] in [marketPackage].
     *
     * Unlisted markets use the generic `market://` URI. The second `%s` in the
     * Meizu template is the caller's package name (`source_apkname`). Other
     * templates have only one placeholder, so applying both replacements to
     * every template avoids a Meizu-specific branch.
     *
     * The vivo URI uses the app store's self-update protocol. It omits
     * `th_update_delay`, so the store starts the update immediately after opening.
     */
    fun buildDetailLink(context: Context, marketPackage: String?, targetPackage: String): String {
        val template = when (marketPackage) {
            HUAWEI_PACKAGE_NAME -> "appmarket://details?id=%s"
            VIVO_PACKAGE_NAME -> "market://details?id=%s&th_name=self_update"
            MEIZU_PACKAGE_NAME -> "mstore://details?package_name=%s&source_apkname=%s"
            SAMSUNG_PACKAGE_NAME -> "samsungapps://ProductDetail/%s"
            else -> GENERIC_DETAIL_LINK_TEMPLATE
        }
        return template.replaceFirst("%s", targetPackage).replaceFirst("%s", context.packageName)
    }

    /**
     * Builds a review deep link for [targetPackage] in [marketPackage].
     *
     * Returns null when no review deep link is available, allowing the caller
     * to fall back to the detail page. Honor supports `market://comment` from
     * [HONOR_COMMENT_MIN_VERSION_CODE] onward.
     *
     * The vivo URI reuses the self-update detail protocol with
     * `th_name=need_comment` to request the comment flow.
     */
    fun buildReviewLink(context: Context, marketPackage: String?, targetPackage: String): String? {
        val template = when (marketPackage) {
            HONOR_PACKAGE_NAME -> if (getVersionCode(context, HONOR_PACKAGE_NAME) >= HONOR_COMMENT_MIN_VERSION_CODE) {
                "market://comment?id=%s"
            } else {
                null
            }

            OPPO_PACKAGE_NAME, OPPO_LEGACY_PACKAGE_NAME -> OPPO_REVIEW_LINK_TEMPLATE
            VIVO_PACKAGE_NAME -> "market://details?id=%s&th_name=need_comment"
            else -> null
        }
        return template?.replaceFirst("%s", targetPackage)
    }

    /**
     * Returns the package name of the first installed market in [allMarketPackages],
     * using the list's priority order, or `null` if none is installed.
     *
     * Detection stops as soon as a match is found. Each package is checked
     * individually with `getPackageInfo`; `getInstalledPackages` is not used
     * because it returns all installed apps and raises additional privacy concerns.
     */
    fun findFirstInstalledPackage(context: Context): String? =
        allMarketPackages.firstOrNull { isPackageInstalled(context, it) }

    /** Returns whether [packageName] is installed; missing package information means it is not installed. */
    private fun isPackageInstalled(context: Context, packageName: String): Boolean {
        return packageInfoOrNull(context, packageName) != null
    }

    /** Returns the versionCode for [packageName], or 0 when it is not installed. */
    private fun getVersionCode(context: Context, packageName: String): Long {
        val packageInfo = packageInfoOrNull(context, packageName) ?: return 0
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            packageInfo.versionCode.toLong()
        }
    }

    /** Returns package information, or null when the package is not installed or is invisible to the caller. */
    private fun packageInfoOrNull(context: Context, packageName: String): PackageInfo? {
        return try {
            getPackageInfo(context, packageName)
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }

    /** API 33-compatible wrapper for `getPackageInfo`. */
    private fun getPackageInfo(context: Context, packageName: String): PackageInfo {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.packageManager.getPackageInfo(
                packageName,
                PackageManager.PackageInfoFlags.of(0)
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(packageName, 0)
        }
    }
}
