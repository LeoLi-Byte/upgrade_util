/// @Describe: Enumeration
///
/// @Author: LiWeNHuI
/// @Date: 2026/10/12

library;

/// The type of app store page to open.
enum UpgradeOpenType {
  /// The app detail page.
  detail,

  /// The review list page.
  ///
  /// iOS only. Opens the App Store review list.
  reviews,

  /// The page for writing a review.
  ///
  /// On iOS, opens the App Store page for writing a review. On Android, some
  /// markets support review deep links (OPPO, vivo, and Honor); others fall
  /// back to the app detail page.
  review,
}
