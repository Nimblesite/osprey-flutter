# ⚠️⚠️⚠️ STOCK FLUTTER SDK — NOT OSPREY ⚠️⚠️⚠️ [STOCK-FLUTTER-QUARANTINE]
# shellcheck shell=bash
# Sourced by every script in scripts/stock-flutter/. Those scripts run Google's real `flutter` and `dart` tools, never
# the Osprey compiler: they only draw or test the REFERENCE that Osprey's port is compared against. Nothing they run
# is Osprey Flutter. No public Make target reaches them; scripts/check-stock-flutter.sh fails CI if one does.
{
    echo "⚠️⚠️⚠️ STOCK FLUTTER SDK — NOT OSPREY ⚠️⚠️⚠️"
    echo "⚠️ $(basename "$0") runs Google's real flutter/dart tools to build the REFERENCE Osprey is compared against."
    echo "⚠️ Nothing here is compiled by Osprey. To run an Osprey Flutter app: make _help"
} >&2
