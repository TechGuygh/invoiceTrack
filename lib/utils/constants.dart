import 'package:flutter/material.dart';

/// App-wide constants for the Ghana SME invoice tracker.
class AppConst {
  AppConst._();

  static const String appName = 'Invoice Tracker GH';
  static const String currencySymbol = 'GH\u20B5';
  static const double defaultVatRate = 15.0;

  static const List<String> paymentMethods = [
    'Cash',
    'Mobile Money (MoMo)',
    'Bank Transfer',
    'POS / Card',
  ];

  static const List<String> customerTypes = [
    'New',
    'Regular',
    'Wholesale',
  ];

  static const List<String> productCategories = [
    'Cooling',
    'Ergonomics',
    'Connectivity',
    'Input Devices',
    'Cables',
    'Carry & Storage',
    'Accessories',
    'Security',
    'Storage',
    'Peripherals',
    'Other',
  ];

  // Quotation statuses stored in the database.
  static const String quotePending = 'Pending';
  static const String quoteAccepted = 'Accepted';
  static const String quoteRejected = 'Rejected';
  static const String quoteExpired = 'Expired'; // display-only, derived

  // Settings keys.
  static const String kBusinessName = 'business_name';
  static const String kOwnerName = 'owner_name';
  static const String kLocation = 'location';
  static const String kPhone = 'phone';
  static const String kEmail = 'email';
  static const String kTin = 'tin';
  static const String kVatRate = 'vat_rate';
}

/// Palette: deep Ghana-forest green with a warm gold accent.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0B5D3B);
  static const Color primaryDark = Color(0xFF07402A);
  static const Color gold = Color(0xFFC9A227);
  static const Color surfaceTint = Color(0xFFF3F7F4);

  static const Color paid = Color(0xFF2E7D32);
  static const Color partial = Color(0xFFF9A825);
  static const Color unpaid = Color(0xFF607D8B);
  static const Color overdue = Color(0xFFC62828);

  static const Color pending = Color(0xFF1565C0);
  static const Color accepted = Color(0xFF2E7D32);
  static const Color rejected = Color(0xFFC62828);
  static const Color expired = Color(0xFF757575);

  static Color forStatusLabel(String label) {
    switch (label) {
      case 'Paid':
        return paid;
      case 'Partial':
        return partial;
      case 'Unpaid':
        return unpaid;
      case 'Overdue':
        return overdue;
      case 'Pending':
        return pending;
      case 'Accepted':
        return accepted;
      case 'Rejected':
        return rejected;
      case 'Expired':
        return expired;
      default:
        return unpaid;
    }
  }
}
