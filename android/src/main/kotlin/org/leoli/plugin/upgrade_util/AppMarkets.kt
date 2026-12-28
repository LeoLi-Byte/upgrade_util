package org.leoli.plugin.upgrade_util

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build

/**
 * 主流厂商应用市场的包名、页面协议与安装检测。
 *
 * 注意：Android 11（API 30）起受包可见性限制，需在 AndroidManifest.xml 中
 * 通过 `<queries>` 声明下列包名，否则安装检测永远返回空结果。
 */
object AppMarkets {
    /** 华为应用市场 */
    const val HUAWEI_PACKAGE_NAME = "com.huawei.appmarket"

    /** 小米应用商店（含红米、POCO） */
    const val XIAOMI_PACKAGE_NAME = "com.xiaomi.market"

    /** OPPO 软件商店（Android 9 起，含 realme、OnePlus） */
    const val OPPO_PACKAGE_NAME = "com.heytap.market"

    /** OPPO 软件商店旧包名（Android 9 之前） */
    const val OPPO_LEGACY_PACKAGE_NAME = "com.oppo.market"

    /** vivo 应用商店（含 iQOO） */
    const val VIVO_PACKAGE_NAME = "com.bbk.appstore"

    /** 荣耀应用市场（独立后的新荣耀机型） */
    const val HONOR_PACKAGE_NAME = "com.hihonor.appmarket"

    /** 三星应用商店 */
    const val SAMSUNG_PACKAGE_NAME = "com.sec.android.app.samsungapps"

    /** 魅族应用商店 */
    const val MEIZU_PACKAGE_NAME = "com.meizu.mstore"

    /** 全部市场包名，顺序即优先级：多个市场并存时取前者。 */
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

    /** 需以 `startActivityForResult` 唤起的市场（OPPO 系对隐式唤起有限制，否则静默失败）。 */
    val startForResultPackages: Set<String> = setOf(OPPO_PACKAGE_NAME, OPPO_LEGACY_PACKAGE_NAME)

    /** 荣耀应用市场支持 `market://comment` 评论协议的最低 versionCode。 */
    private const val HONOR_COMMENT_MIN_VERSION_CODE = 160036301L

    /** 未收录品牌协议时使用的通用详情页协议模板，`%s` 为包名占位。 */
    private const val GENERIC_DETAIL_LINK_TEMPLATE = "market://details?id=%s"

    /** OPPO 系市场通用的写评论深链，`%s` 为包名占位。 */
    private const val OPPO_REVIEW_LINK_TEMPLATE = "oaps://mk/developer/comment?pkg=%s"

    /**
     * 构建 [marketPackage] 中 [targetPackage] 的详情页链接，未收录的市场使用 `market://` 通用协议。
     *
     * 魅族模板的第二个 `%s` 为调用方包名（`source_apkname`）；其他模板没有第二个占位符，
     * 因此统一执行两次替换即可，无需单独判断魅族。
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
     * 构建 [marketPackage] 中 [targetPackage] 的写评论深链，无可用深链时返回 null，由调用方落地详情页。
     *
     * 荣耀从 [HONOR_COMMENT_MIN_VERSION_CODE] 起支持 `market://comment`。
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
     * 按 [allMarketPackages] 的优先级返回首个已安装的市场包名，全部未安装时返回 null。
     *
     * 命中后立即停止探测，避免一次跳转前查询全部市场。逐包调用 `getPackageInfo`，
     * 不使用会读取整机应用列表的 `getInstalledPackages`，以降低隐私合规风险。
     */
    fun findFirstInstalledPackage(context: Context): String? =
        allMarketPackages.firstOrNull { isPackageInstalled(context, it) }

    /** 判断 [packageName] 是否已安装；查询不到包信息即视为未安装。 */
    private fun isPackageInstalled(context: Context, packageName: String): Boolean {
        return packageInfoOrNull(context, packageName) != null
    }

    /** 返回 [packageName] 的 versionCode，未安装时返回 0。 */
    private fun getVersionCode(context: Context, packageName: String): Long {
        val packageInfo = packageInfoOrNull(context, packageName) ?: return 0
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packageInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            packageInfo.versionCode.toLong()
        }
    }

    /** 查询包信息；未安装或对当前调用方不可见时返回 null。 */
    private fun packageInfoOrNull(context: Context, packageName: String): PackageInfo? {
        return try {
            getPackageInfo(context, packageName)
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }

    /** `getPackageInfo` 的 API 33 兼容封装。 */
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
