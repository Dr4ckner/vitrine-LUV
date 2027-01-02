#!/bin/sh
# Builds and runs the tab identity check for the Mac: Shared/Navigation/StockTabs.m as the tweak compiles it, shim/
# standing in for UIKit. With a path to a Spotify.app it reads that Spotify's strings, else stand-ins.
set -e
cd "$(dirname "$0")"
SRC=../../tweak/Sources
rm -rf build; mkdir -p build/SPTStrings.bundle build/Strings.xcassets
if [ -n "$1" ]; then
    cp "$1"/SPTStrings.bundle/Assets.car "$1"/SPTStrings.bundle/Info.plist build/SPTStrings.bundle/
else
    asset() {
        mkdir "build/Strings.xcassets/_i18n.$1.dataset"
        printf '%s' "$2" > "build/Strings.xcassets/_i18n.$1.dataset/strings.json"
        echo '{"data":[{"idiom":"universal","filename":"strings.json"}],"info":{"author":"xcode","version":1}}' > "build/Strings.xcassets/_i18n.$1.dataset/Contents.json"
    }
    echo '{"info":{"author":"xcode","version":1}}' > build/Strings.xcassets/Contents.json
    asset KEYS '["Other:sTitle","NavigationUI_TabBarItemsImpl:sNavTitleHome","NavigationUI_TabBarItemsImpl:sNavTitleSearch","NavigationUI_TabBarItemsImpl:sNavTitleCollection","CreateMenu_TabBarItemImpl:sNavTitleCreate","PremiumUpsell_TabBarItemImpl:sNavTitleUpsellPremium","Other:sNavTitleHome","Other:sEdit","Other:sEditToo","Album_PageImpl:sAlbumRelatedReleasesSectionTitle","Creator_CreatorPageImpl:sSectionTitleFeaturingCreator","Creator_CreatorPageImpl:sSectionTitleAppearsOn","Creator_CreatorPageImpl:sSectionTitleFansAlsoLike"]'
    asset INDEX '{"en":0,"de":0,"fi":0,"ja":0,"ru":0}'
    asset en '["No tab of Spotify'"'"'s","Home","Search","Your Library","Create","Premium","Search","Edit","Edit","More by %1$@","Featuring %1$@","Appears On","Fans Also Like"]'
    asset de '["Anderes","Start","Suche","Bibliothek","Erstellen","Premium","Suche","Bearbeiten","Ändern","Mehr von %1$@","Mit %1$@","Erscheint auf","Was anderen Fans gefällt"]'
    # Three more languages for the headings alone, the places of the tabs left empty.
    asset fi '["","","","","","","","","","Lisää artistilta %1$@","Mukana %1$@","Mukana näissä","Fanien kuuntelulistalla"]'
    asset ja '["","","","","","","","","","%1$@の他の作品","%1$@をフィーチャー","参加作品","ファンの間で人気"]'
    asset ru '["","","","","","","","","","%1$@: другая музыка","%1$@","Еще с этим исполнителем","Поклонникам также нравится"]'
    xcrun actool --compile build/SPTStrings.bundle --platform macosx --minimum-deployment-target 14.0 build/Strings.xcassets > build/actool.log
    plutil -create xml1 build/SPTStrings.bundle/Info.plist
    plutil -insert CFBundleIdentifier -string com.vitrine.stocktabs.strings build/SPTStrings.bundle/Info.plist
fi
xcrun clang -fobjc-arc -Wall -Werror -I shim -I "$SRC" check.m "$SRC/Shared/Navigation/StockTabs.m" "$SRC/Shared/Navigation/BarTabs.m" \
    "$SRC/Native/Navbar/NavbarLayout.m" "$SRC/Redesigned/Navbar/NavbarLayout.m" \
    "$SRC/Shared/Gestures/TapActionStore.m" "$SRC/Core/SGPrefs.m" \
    -framework AppKit -framework QuartzCore -o build/stock-tabs-check
# Spotify in German, which the names of now and the words of its controls are looked up in.
mkdir -p build/en.lproj build/de.lproj build/fi.lproj build/ja.lproj build/ru.lproj
build/stock-tabs-check -AppleLanguages '(de)'
# And the headings of its pages in languages that put the name first, leave it alone, or start two headings alike.
for language in en fi ja ru; do build/stock-tabs-check -AppleLanguages "($language)"; done
