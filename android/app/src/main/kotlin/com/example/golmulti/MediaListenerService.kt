package com.example.golmulti

import android.service.notification.NotificationListenerService

/**
 * Empty notification listener. Android only lets an app read other apps'
 * media sessions (Bluetooth music, Spotify...) when the user enables it as a
 * notification listener; notifications themselves are not read.
 */
class MediaListenerService : NotificationListenerService()
