package org.leoli.plugin.upgrade_util

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** Android implementation of upgrade_util for opening market detail and review-writing pages. */
class UpgradeUtilPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {
    /** Method channel used for Flutter communication; registered when the engine attaches and unregistered when it detaches. */
    private lateinit var channel: MethodChannel

    private lateinit var context: Context

    /** Foreground activity used to launch markets in [AppMarkets.startForResultPackages]; `null` when no activity is attached. */
    private var activity: Activity? = null

    /**
     * The highest-priority installed vendor market package, or null when none is installed.
     *
     * Detection runs once on first access based on [AppMarkets], and the result
     * is cached for both [launchDetail] and [launchReview].
     *
     * Initialization is intentionally lazy so installed packages are not queried
     * until the user initiates a launch. In the intended integration, this action
     * happens after the host app's privacy-policy consent flow, so detection does
     * not access installed-app information during startup and reduces app-store
     * privacy-review risk.
     */
    private val installedMarketPackage: String? by lazy {
        AppMarkets.findFirstInstalledPackage(context)
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "upgrade_util")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "launchDetail" -> launchDetail(call, result)
            "launchReview" -> launchReview(call, result)
            else -> result.notImplemented()
        }
    }

    /**
     * Opens the app market detail page.
     *
     * Prefers the detected market's vendor-specific URI with an explicit package.
     * Falls back to the generic `market://` URI when no market is detected or
     * the market has no vendor-specific URI.
     */
    private fun launchDetail(call: MethodCall, result: Result) {
        result.success(openDetail(installedMarketPackage, getTargetPackage(call)))
    }

    /**
     * Opens the app market's review-writing page.
     *
     * Prefers the detected market's review deep link with an explicit package.
     * Falls back to the app detail page when no review deep link exists or
     * opening it fails.
     */
    private fun launchReview(call: MethodCall, result: Result) {
        val marketPackage = installedMarketPackage
        val targetPackage = getTargetPackage(call)
        val uri = AppMarkets.buildReviewLink(context, marketPackage, targetPackage)
        val opened = uri != null && openUri(uri, marketPackage)
        result.success(opened || openDetail(marketPackage, targetPackage))
    }

    /** Opens the detail page for [targetPackage] in [marketPackage]. */
    private fun openDetail(marketPackage: String?, targetPackage: String): Boolean {
        return openUri(AppMarkets.buildDetailLink(context, marketPackage, targetPackage), marketPackage)
    }

    /** Target app package for this launch; defaults to the host app. */
    private fun getTargetPackage(call: MethodCall): String {
        return call.argument<String>("packageName") ?: context.packageName
    }

    /**
     * Opens the specified URI.
     *
     * Checks [canLaunch] before starting the intent and returns `false` if no
     * activity can handle it.
     *
     * OPPO markets in [AppMarkets.startForResultPackages] do not reliably support
     * implicit launches. When a foreground activity is available, this method uses
     * `startActivityForResult`; otherwise, it uses a standard activity launch.
     *
     * @param uri The URI to open.
     * @param marketPackage The optional package name of the target market. If `null`, the system chooses the handler.
     * @return `true` if the launch request was started successfully; `false` otherwise. This does not report subsequent user actions in the market.
     */
    private fun openUri(uri: String, marketPackage: String?): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri)).setPackage(marketPackage)
            if (!canLaunch(intent)) {
                return false
            }
            val foreground = activity
            if (marketPackage in AppMarkets.startForResultPackages && foreground != null) {
                foreground.startActivityForResult(intent, REQUEST_CODE_MARKET)
            } else {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
            }
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    /**
     * Returns whether [intent] has a component that can handle it.
     *
     * On Android 11 and later, explicitly targeted market packages are visible
     * through the manifest's `<queries>` declarations. Generic `market://`
     * intents without an explicit package rely on the intent declaration in
     * `<queries>`. On emulators without an app market, `resolveActivity` may
     * return [FALLBACK_COMPONENT], which is treated as a failed launch.
     */
    private fun canLaunch(intent: Intent): Boolean {
        val componentName = intent.resolveActivity(context.packageManager) ?: return false
        return componentName.toShortString() != FALLBACK_COMPONENT
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    companion object {
        /** Request code used when launching a market with [Activity.startActivityForResult]. */
        private const val REQUEST_CODE_MARKET = 100

        /** System fallback component used on emulators without an app market; resolving to it means the URI cannot be launched. */
        private const val FALLBACK_COMPONENT = "{com.android.fallback/com.android.fallback.Fallback}"
    }
}