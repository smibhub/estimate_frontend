import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart';

class Formatters {
  static String formatCurrency(double amount, {String currency = 'INR'}) {
    final currencySymbol = getCurrencySymbol(currency);
    final numberFormat = NumberFormat('#,##,##0.00', 'en_IN');
    if (currency == 'INR') {
      return '$currencySymbol ${numberFormat.format(amount)}';
    } else {
      final stdFormat = NumberFormat('#,##0.00', 'en_US');
      return '$currencySymbol ${stdFormat.format(amount)}';
    }
  }

  static String getCurrencySymbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'INR':
        return '₹';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      default:
        return currency;
    }
  }

  static String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  static Color getStatusColor(String status) {
    switch (status) {
      case AppConstants.statusDraft:
        return AppColors.statusDraft;
      case AppConstants.statusSent:
        return AppColors.statusSent;
      case AppConstants.statusAccepted:
        return AppColors.statusAccepted;
      case AppConstants.statusRejected:
        return AppColors.statusRejected;
      default:
        return AppColors.textSecondary;
    }
  }

  static Color getStatusBgColor(String status) {
    switch (status) {
      case AppConstants.statusDraft:
        return AppColors.statusDraftBg;
      case AppConstants.statusSent:
        return AppColors.statusSentBg;
      case AppConstants.statusAccepted:
        return AppColors.statusAcceptedBg;
      case AppConstants.statusRejected:
        return AppColors.statusRejectedBg;
      default:
        return AppColors.divider;
    }
  }
}

