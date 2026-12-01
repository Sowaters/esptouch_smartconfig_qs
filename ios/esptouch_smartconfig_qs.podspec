#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint esptouch_smartconfig_qs.podspec' to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'esptouch_smartconfig_qs'
  s.version          = '1.1.1'
  s.summary          = 'Flutter plugin for ESP-TOUCH SmartConfig Wi-Fi provisioning.'
  s.description      = <<-DESC
Flutter plugin that wraps Espressif's ESP-TOUCH SmartConfig protocol for Android
and iOS, exposing Wi-Fi information and provisioning results through streams.
                       DESC
  s.homepage         = 'https://github.com/Sowaters/esptouch_smartconfig_qs'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Sowaters' => 'Sowaters@users.noreply.github.com' }
  s.source           = { :path => '.' }
  # Swift Package Manager 与 CocoaPods 共用同一套源码（Sources/esptouch_smartconfig_qs）。
  s.source_files = 'esptouch_smartconfig_qs/Sources/esptouch_smartconfig_qs/**/*.{h,m}'
  s.public_header_files = 'esptouch_smartconfig_qs/Sources/esptouch_smartconfig_qs/include/**/*.h'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'

  # Flutter.framework does not contain a i386 slice.
  # s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
