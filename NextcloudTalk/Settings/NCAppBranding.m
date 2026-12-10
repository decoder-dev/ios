/**
 * SPDX-FileCopyrightText: 2020 Nextcloud GmbH and Nextcloud contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#import "NCAppBranding.h"

#import "TalkAccount.h"
#import "TalkCapabilities.h"
#import "ServerCapabilities.h"
#import "FederatedCapabilities.h"

#import "NextcloudTalk-Swift.h"

typedef enum NCTextColorStyle {
    NCTextColorStyleLight = 0,
    NCTextColorStyleDark
} NCTextColorStyle;

@implementation NCAppBranding

#pragma mark - App configuration

NSString * const talkAppName = @"DecoderSecure";
NSString * const filesAppName = @"Nextcloud";
NSString * const copyright = @"© 2026 DecoderSecure";
NSString * const bundleIdentifier = @"com.decoder.Talk";
NSString * const groupIdentifier = @"group.com.decoder.Talk";
NSString * const appsGroupIdentifier = @"group.com.nextcloud.apps";
NSString * const pushNotificationServer = @"https://push-notifications.nextcloud.com";
NSString * const privacyURL = @"https://202.49.176.64.sslip.io";
BOOL const isBrandedApp = YES;
BOOL const multiAccountEnabled = NO;
BOOL const useAppsGroup = NO;
BOOL const forceDomain = NO;
NSString * const domain = @"https://202.49.176.64.sslip.io";
NSString * const appAlternateVersion = @"";

+ (NSString *)getAppVersionString
{
    if ([appAlternateVersion length] > 0) {
        return appAlternateVersion;
    }

    NSString *appVersion = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    return appVersion;
}

#pragma mark - Theming

NSString * const brandColorHex = @"#782C41";
NSString * const brandTextColorHex = @"#FFFFFF";
static NSString * const brandAccentLightHex = @"#794E17";
static NSString * const brandAccentDarkHex = @"#DEBA76";
BOOL const customNavigationLogo = YES;
BOOL const useServerThemimg = NO;

+ (UIColor *)brandColor
{
    return [NCUtils colorFromHexString:brandColorHex];
}

+ (UIColor *)brandTextColor
{
    return [NCUtils colorFromHexString:brandTextColorHex];
}

+ (UIColor *)themeColor
{
    UIColor *color = [NCUtils colorFromHexString:brandColorHex];
    if (useServerThemimg) {
        TalkAccount *activeAccount = [[NCDatabaseManager sharedInstance] activeAccount];
        ServerCapabilities *serverCapabilities = [[NCDatabaseManager sharedInstance] serverCapabilitiesForAccountId:activeAccount.accountId];
        if (serverCapabilities && serverCapabilities.color) {
            UIColor *themeColor = [NCUtils colorFromHexString:serverCapabilities.color];
            if (themeColor) {
                color = themeColor;
            }
        }
    }
    return color;
}

+ (UIColor *)themeTextColor
{
    UIColor *textColor = [NCUtils colorFromHexString:brandTextColorHex];
    if (useServerThemimg) {
        TalkAccount *activeAccount = [[NCDatabaseManager sharedInstance] activeAccount];
        ServerCapabilities *serverCapabilities = [[NCDatabaseManager sharedInstance] serverCapabilitiesForAccountId:activeAccount.accountId];
        if (serverCapabilities && serverCapabilities.colorText) {
            UIColor *themeTextColor = [NCUtils colorFromHexString:serverCapabilities.colorText];
            if (themeTextColor) {
                textColor = themeTextColor;
            }
        }
    }
    return textColor;
}

+ (UIColor *)elementColor
{
    if (isBrandedApp && !useServerThemimg) {
        return [self getDynamicColor:[NCUtils colorFromHexString:brandAccentLightHex]
                        withDarkMode:[NCUtils colorFromHexString:brandAccentDarkHex]];
    }

    TalkAccount *activeAccount = [[NCDatabaseManager sharedInstance] activeAccount];
    ServerCapabilities *serverCapabilities = [[NCDatabaseManager sharedInstance] serverCapabilitiesForAccountId:activeAccount.accountId];
    if (serverCapabilities) {
        UIColor *elementColorBright = [NCUtils colorFromHexString:serverCapabilities.colorElementBright];
        UIColor *elementColorDark = [NCUtils colorFromHexString:serverCapabilities.colorElementDark];

        if (elementColorBright && elementColorDark) {
            return [self getDynamicColor:elementColorBright withDarkMode:elementColorDark];
        }

        UIColor *color = [NCUtils colorFromHexString:serverCapabilities.colorElement];
        if (color) {
            return color;
        }
    }
    
    UIColor *elementColor = [NCUtils colorFromHexString:brandColorHex];
    return elementColor;
}

+ (UIColor *)getDynamicColor:(UIColor *)lightModeColor withDarkMode:(UIColor *)darkModeColor
{
    return [UIColor colorWithDynamicProvider:^UIColor * _Nonnull(UITraitCollection * _Nonnull traits) {
        if (traits.userInterfaceStyle == UIUserInterfaceStyleDark) {
            return darkModeColor;
        }
        
        return lightModeColor;
    }];
}

+ (UIImage *)navigationLogoImage
{
    if (@available(iOS 26.0, *)) {
        if (!customNavigationLogo) {
            return [[UIImage imageNamed:@"navigationLogo"] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        }
    }

    NSString *imageName = @"navigationLogo";
    if (!customNavigationLogo) {
        if (useServerThemimg && [self textColorStyleForBackgroundColor:[self themeColor]] == NCTextColorStyleDark) {
            imageName = @"navigationLogoDark";
        } else if ([self brandTextColorStyle] == NCTextColorStyleDark) {
            imageName = @"navigationLogoDark";
        }
    }
    return [UIImage imageNamed:imageName];
}

+ (UIColor *)placeholderColor
{
    return [UIColor placeholderTextColor];
}

+ (UIColor *)backgroundColor
{
    return [self getDynamicColor:[NCUtils colorFromHexString:@"#FCF9F4"]
                    withDarkMode:[NCUtils colorFromHexString:@"#101014"]];
}

+ (UIColor *)surfaceColor
{
    return [self getDynamicColor:[NCUtils colorFromHexString:@"#F2EBE0"]
                    withDarkMode:[NCUtils colorFromHexString:@"#211D23"]];
}

+ (UIColor *)chatBubbleColorForOwnMessage:(BOOL)own
{
    // Keep the familiar iOS Messages distinction while carrying the DecoderSecure plum accent.
    // Incoming bubbles stay neutral; outgoing bubbles remain readable with the system label color.
    return [self getDynamicColor:[NCUtils colorFromHexString:(own ? @"#EBD2DC" : @"#F1F1F5")]
                    withDarkMode:[NCUtils colorFromHexString:(own ? @"#60364B" : @"#28282E")]];
}

+ (UIColor *)chatMetadataColorForOwnMessage:(BOOL)own
{
    return [self getDynamicColor:[NCUtils colorFromHexString:(own ? @"#603747" : @"#58565E")]
                    withDarkMode:[NCUtils colorFromHexString:(own ? @"#E8C9D7" : @"#CAC8D0")]];
}

+ (UIColor *)avatarPlaceholderColor
{
    UIColor *light = [NCUtils colorFromHexString:@"#dbdbdb"];
    UIColor *dark = [NCUtils colorFromHexString:@"#3b3b3b"];

    return [self getDynamicColor:light withDarkMode:dark];
}

+ (UIStatusBarStyle)statusBarStyleForBrandColor
{
    return [self statusBarStyleForTextColorStyle:[self brandTextColorStyle]];
}

+ (UIStatusBarStyle)statusBarStyleForThemeColor
{
    if (useServerThemimg) {
        NCTextColorStyle style = [self textColorStyleForBackgroundColor:[self themeColor]];
        return [self statusBarStyleForTextColorStyle:style];
    }
    return [self statusBarStyleForBrandColor];
}

+ (UIStatusBarStyle)statusBarStyleForTextColorStyle:(NCTextColorStyle)style
{
    if (style == NCTextColorStyleDark) {
        return UIStatusBarStyleDarkContent;
    }

    return UIStatusBarStyleLightContent;
}

+ (NCTextColorStyle)brandTextColorStyle
{
    // Dark style when brand text color is black
    if ([brandTextColorHex isEqualToString:@"#000000"]) {
        return NCTextColorStyleDark;
    }
    
    // Light style when brand text color is white
    if ([brandTextColorHex isEqualToString:@"#FFFFFF"]) {
        return NCTextColorStyleLight;
    }
    
    // Check brand-color luma when brand-text-color is neither black nor white
    return [self textColorStyleForBackgroundColor:[self brandColor]];
}

+ (NCTextColorStyle)textColorStyleForBackgroundColor:(UIColor *)color
{
    CGFloat luma = [NCUtils calculateLumaFromColor:color];
    return (luma > 0.6) ? NCTextColorStyleDark : NCTextColorStyleLight;
}

+ (void)styleViewController:(UIViewController *)controller {
    UIColor *themeColor = [NCAppBranding themeColor];
    UINavigationController *navigationController = [controller isKindOfClass:UINavigationController.class]
        ? (UINavigationController *)controller : controller.navigationController;

    controller.view.backgroundColor = [self backgroundColor];
    controller.view.tintColor = [self elementColor];
    if ([controller isKindOfClass:UITableViewController.class]) {
        UITableView *tableView = ((UITableViewController *)controller).tableView;
        tableView.separatorColor = [self getDynamicColor:[NCUtils colorFromHexString:@"#DED5CC"]
                                          withDarkMode:[NCUtils colorFromHexString:@"#3B343D"]];
    }

    if (@available(iOS 26.0, *)) {
        navigationController.navigationBar.translucent = YES;
        navigationController.navigationBar.tintColor = [self elementColor];
        controller.navigationItem.searchController.searchBar.searchTextField.tintColor = [self elementColor];
        return;
    }

    [navigationController.navigationBar setTitleTextAttributes:@{NSForegroundColorAttributeName:[NCAppBranding themeTextColor]}];
    navigationController.navigationBar.barTintColor = [NCAppBranding themeColor];
    navigationController.navigationBar.tintColor = [NCAppBranding themeTextColor];
    navigationController.navigationBar.translucent = NO;
    controller.tabBarController.tabBar.tintColor = [NCAppBranding themeColor];

    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = themeColor;
    appearance.titleTextAttributes = @{NSForegroundColorAttributeName:[NCAppBranding themeTextColor]};
    controller.navigationItem.standardAppearance = appearance;
    controller.navigationItem.compactAppearance = appearance;
    controller.navigationItem.scrollEdgeAppearance = appearance;

    // Fix uisearchcontroller animation
    controller.extendedLayoutIncludesOpaqueBars = YES;

    UISearchController *searchController = controller.navigationItem.searchController;

    if (searchController) {
        searchController.searchBar.searchTextField.backgroundColor = [NCUtils searchbarBGColorForColor:themeColor];
        searchController.searchBar.tintColor = [NCAppBranding themeTextColor];
        [searchController.searchBar setScopeBarButtonTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys:[NCAppBranding themeTextColor], NSForegroundColorAttributeName, nil] forState:UIControlStateNormal];
        [searchController.searchBar setScopeBarButtonTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys:[NCAppBranding themeTextColor], NSForegroundColorAttributeName, nil] forState:UIControlStateSelected];
        searchController.searchBar.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        controller.navigationItem.preferredSearchBarPlacement = UINavigationItemSearchBarPlacementStacked;

        UITextField *searchTextField = [searchController.searchBar valueForKey:@"searchField"];
        UIButton *clearButton = [searchTextField valueForKey:@"_clearButton"];
        searchTextField.tintColor = [NCAppBranding themeTextColor];
        searchTextField.textColor = [NCAppBranding themeTextColor];
        dispatch_async(dispatch_get_main_queue(), ^{
            // Search bar placeholder
            searchTextField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Search", nil)
                                                                                    attributes:@{NSForegroundColorAttributeName:[[NCAppBranding themeTextColor] colorWithAlphaComponent:0.5]}];
            // Search bar search icon
            UIImageView *searchImageView = (UIImageView *)searchTextField.leftView;
            searchImageView.image = [searchImageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            [searchImageView setTintColor:[[NCAppBranding themeTextColor] colorWithAlphaComponent:0.5]];
            // Search bar search clear button
            UIImage *clearButtonImage = [clearButton.imageView.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            [clearButton setImage:clearButtonImage forState:UIControlStateNormal];
            [clearButton setImage:clearButtonImage forState:UIControlStateHighlighted];
            [clearButton setTintColor:[NCAppBranding themeTextColor]];
        });

        [controller setNeedsStatusBarAppearanceUpdate];
    }
}

@end
