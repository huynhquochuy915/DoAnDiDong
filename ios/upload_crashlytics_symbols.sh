#!/bin/sh
# Tải dSYM lên Firebase Crashlytics sau khi build Release/Profile.
# Cần file ios/Runner/GoogleService-Info.plist tải từ Firebase Console.
# Thiếu file hoặc công cụ thì chỉ cảnh báo, không làm hỏng bản build.
case "$CONFIGURATION" in Debug*) exit 0 ;; esac

PLIST="$SRCROOT/Runner/GoogleService-Info.plist"
if [ ! -f "$PLIST" ]; then
  echo "warning: Crashlytics: thiếu Runner/GoogleService-Info.plist, bỏ qua upload dSYM"
  exit 0
fi

# Swift Package Manager (DerivedData) hoặc CocoaPods
UPLOAD="$PODS_ROOT/FirebaseCrashlytics/upload-symbols"
if [ ! -x "$UPLOAD" ]; then
  UPLOAD=$(find "${BUILD_DIR%/Build/*}" "$HOME/Library/Developer/Xcode/DerivedData" \
    -type f -path "*firebase-ios-sdk/Crashlytics/upload-symbols" 2>/dev/null | head -n 1)
fi
if [ -z "$UPLOAD" ] || [ ! -x "$UPLOAD" ]; then
  echo "warning: Crashlytics: không tìm thấy upload-symbols, bỏ qua upload dSYM"
  exit 0
fi

"$UPLOAD" -gsp "$PLIST" -p ios "$DWARF_DSYM_FOLDER_PATH" \
  || echo "warning: Crashlytics: upload dSYM thất bại"
exit 0
