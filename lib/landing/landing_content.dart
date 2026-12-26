import 'package:flutter/widgets.dart';

import '../core/tiles/tile_catalog.dart';

/// A tool shown with a screenshot of it.
class Highlight {
  const Highlight(this.tile, this.shot, this.text);

  final TileDefinition tile;

  /// File name in `web/shots/`.
  final String shot;
  final String text;

  IconData get icon => tile.icon;
  String get name => tile.name;
}

final highlights = [
  const Highlight(
    paymentQrTile,
    'payment_qr',
    'Your QR opens full screen at full brightness, even from the lock screen.',
  ),
  const Highlight(
    dataPackTile,
    'data_pack',
    'See the data and days left in your pack, and your SIM balance.',
  ),
  const Highlight(
    bsDateTile,
    'nepali_date',
    'The Bikram Sambat date on a tile, with the full Patro calendar behind it.',
  ),
  const Highlight(
    notificationVaultTile,
    'notification_vault',
    'Find alerts and OTPs you swiped away. They are saved on your phone only.',
  ),
  const Highlight(
    publicModeTile,
    'public_mode',
    'Lock private apps and hide your tiles before you hand your phone over.',
  ),
  const Highlight(
    volumeTile,
    'volume',
    'Media, ringtone, notifications, alarm and calls, each with its own slider.',
  ),
];

/// Every Quick Settings tile the app adds.
final allTiles = [
  paymentQrTile,
  dataPackTile,
  balanceCheckTile,
  bsDateTile,
  notificationVaultTile,
  publicModeTile,
  volumeTile,
  remindersTile,
  quickTextsTile,
  qrScannerTile,
  profilesTile,
  caffeineTile,
  batteryTile,
  screenshotTile,
  grayscaleTile,
  fontSizeTile,
  animationSpeedTile,
  privateDnsTile,
  wirelessDebuggingTile,
  for (var slot = 1; slot <= 4; slot++) appScreenTimeTileForSlot(slot),
];
