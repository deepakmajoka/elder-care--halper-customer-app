import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../constants/api_constants.dart';

class BookingSocketService {
  io.Socket? _socket;
  String? _joinedBookingId;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  void connectAndJoin({
    required String bookingId,
    required void Function(Map<String, dynamic> data) onBookingUpdated,
    void Function(Map<String, dynamic> data)? onPartnerLocationUpdate,
    void Function(Map<String, dynamic> data)? onSosAlert,
    void Function(bool connected)? onConnectionChanged,
  }) {
    disconnect();
    _joinedBookingId = bookingId;

    final socket = io.io(
      ApiConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );

    socket.onConnect((_) {
      _isConnected = true;
      onConnectionChanged?.call(true);
      if (_joinedBookingId != null) {
        socket.emit('join_booking', {'bookingId': _joinedBookingId});
      }
    });

    socket.onDisconnect((_) {
      _isConnected = false;
      onConnectionChanged?.call(false);
    });

    socket.on('booking_updated', (payload) {
      if (payload is Map) {
        onBookingUpdated(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('partner_location_update', (payload) {
      if (payload is Map && onPartnerLocationUpdate != null) {
        onPartnerLocationUpdate(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('companion_location', (payload) {
      if (payload is Map && onPartnerLocationUpdate != null) {
        onPartnerLocationUpdate(Map<String, dynamic>.from(payload));
      }
    });

    socket.on('sos_alert', (payload) {
      if (payload is Map && onSosAlert != null) {
        onSosAlert(Map<String, dynamic>.from(payload));
      }
    });

    socket.onConnectError((err) {
      debugPrint('[CareBuddy Socket] Connect error: $err');
    });

    _socket = socket;
    socket.connect();
  }

  void disconnect() {
    final socket = _socket;
    if (socket != null) {
      if (_joinedBookingId != null) {
        socket.emit('leave_booking', {'bookingId': _joinedBookingId});
      }
      socket.disconnect();
      socket.dispose();
    }
    _socket = null;
    _joinedBookingId = null;
    _isConnected = false;
  }
}
