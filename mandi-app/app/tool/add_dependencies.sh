#!/usr/bin/env bash
# Adds the app's packages at the latest versions compatible with your Flutter SDK.
# Run from mandi-app/app:  bash tool/add_dependencies.sh
set -euo pipefail

flutter pub add \
  firebase_core firebase_auth cloud_firestore cloud_functions firebase_storage \
  firebase_messaging firebase_app_check firebase_crashlytics firebase_analytics \
  go_router shared_preferences connectivity_plus uuid \
  geolocator url_launcher share_plus \
  pdf printing image_picker flutter_image_compress file_picker excel \
  local_auth fl_chart

# Later (Phase 1, when printing is built): a Bluetooth ESC/POS thermal printer package.
