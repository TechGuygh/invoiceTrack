import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/product.dart';
import '../models/quotation.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

/// Builds the 6-sheet Excel workbook matching the original
/// "SME Ghana Invoice & Quotation Tracker" spreadsheet layout.
class ExcelExportService {
  ExcelExportService._();

  static TextCellValue _t(String value) => TextCellValue(value);
  static DoubleCellValue _d(double value) =>
      DoubleCellValue(double.parse(value.toStringAsFixed(2)));
  static IntCellValue _i(int value) => IntCellValue(value);

  static Future<String> buildWorkbookFile({
    required List<Invoice> invoices,
    required List<Quotation> quotations,
    required List<Product> products,
    required List<Customer> customers,
    required Map<int, double> customerTotals,
    required Map<String, String> settings,
  }) async {
    final excel = Excel.createExcel();

    _buildInstructions(excel, settings);
    _buildInvoiceSheet(excel, invoices);
    _buildQuotationSheet(excel, quotations);
    _buildProductSheet(excel, products);
    _buildCustomerSheet(excel, customers, customerTotals);
    _buildMonthlySummary(excel, invoices, quotations);

    excel.delete('Sheet1');

    final bytes = excel.save();
    if (bytes == null) {
      throw Exception('Failed to encode the Excel workbook.');
    }
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now();
    final name =
        'Invoice_Tracker_Export_${stamp.year}-${stamp.month.toString().padLeft(2, '0')}-${stamp.day.toString().padLeft(2, '0')}.xlsx';
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static void _buildInstructions(Excel excel, Map<String, String> settings) {
    final sheet = excel['Instructions'];
    String setting(String key, String fallback) {
      final value = settings[key]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final rows = <List<TextCellValue>>[
      [_t('INVOICE & QUOTATION TRACKER — LAPTOP ACCESSORIES SHOP')],
      [
        _t('Currency: GHS (Ghanaian Cedi)  |  VAT Rate: ${setting(AppConst.kVatRate, '15')}%  |  Business Type: Sole Proprietorship')
      ],
      [_t('')],
      [_t('Exported from the Invoice Tracker GH mobile app')],
      [_t('')],
      [_t('Sheet'), _t('Purpose')],
      [_t('Invoice Tracker'), _t('Every sale invoice issued to customers')],
      [_t('Quotation Tracker'), _t('Price quotes / estimates sent before a confirmed sale')],
      [_t('Product Catalog'), _t('Laptop accessories list, prices, and stock levels')],
      [_t('Customer List'), _t('Customer contact details and lifetime purchases')],
      [_t('Monthly Summary'), _t('Revenue, VAT, collections, and outstanding by month')],
      [_t('')],
      [_t('BUSINESS INFORMATION')],
      [_t('Business Name:'), _t(setting(AppConst.kBusinessName, '—'))],
      [_t('Owner / Proprietor:'), _t(setting(AppConst.kOwnerName, '—'))],
      [_t('Location:'), _t(setting(AppConst.kLocation, '—'))],
      [_t('Phone:'), _t(setting(AppConst.kPhone, '—'))],
      [_t('Email:'), _t(setting(AppConst.kEmail, '—'))],
      [_t('GRA Tax Identification Number (TIN):'), _t(setting(AppConst.kTin, '—'))],
    ];
    for (final row in rows) {
      sheet.appendRow(row);
    }
    sheet.setColumnWidth(0, 38);
    sheet.setColumnWidth(1, 55);
  }

  static void _buildInvoiceSheet(Excel excel, List<Invoice> invoices) {
    final sheet = excel['Invoice Tracker'];
    sheet.appendRow([
      _t('Invoice #'), _t('Date'), _t('Due Date'), _t('Customer Name'),
      _t('Customer Phone'), _t('Item / Description'), _t('Qty'),
      _t('Unit Price (GHS)'), _t('Subtotal (GHS)'), _t('Discount (%)'),
      _t('Discount Amt (GHS)'), _t('Net Amount (GHS)'), _t('VAT (GHS)'),
      _t('Total Incl. VAT (GHS)'), _t('Amount Paid (GHS)'),
      _t('Balance Due (GHS)'), _t('Payment Method'), _t('Payment Date'),
      _t('Status'), _t('Notes'),
    ]);

    final sorted = [...invoices]..sort((a, b) => a.date.compareTo(b.date));
    for (final invoice in sorted) {
      var firstRow = true;
      for (final item in invoice.items) {
        sheet.appendRow([
          _t(firstRow ? invoice.number : ''),
          _t(firstRow ? fmtDate(invoice.date) : ''),
          _t(firstRow ? fmtDate(invoice.dueDate) : ''),
          _t(firstRow ? invoice.customerName : ''),
          _t(firstRow ? invoice.customerPhone : ''),
          _t(item.description),
          _i(item.qty),
          _d(item.unitPrice),
          _d(item.subtotal),
          _d(item.discountPercent),
          _d(item.discountAmount),
          _d(item.netAmount),
          _d(item.vatAmount(invoice.vatRate)),
          _d(item.totalInclVat(invoice.vatRate)),
          if (firstRow) _d(invoice.amountPaid) else _t(''),
          if (firstRow) _d(invoice.balanceDue) else _t(''),
          _t(firstRow ? (invoice.paymentMethod ?? '') : ''),
          _t(firstRow ? fmtDate(invoice.paymentDate) : ''),
          _t(firstRow ? invoice.status.label : ''),
          _t(firstRow ? invoice.notes : ''),
        ]);
        firstRow = false;
      }
    }

    const widths = [12.0, 12.0, 12.0, 20.0, 16.0, 32.0, 6.0, 16.0, 15.0, 12.0, 17.0, 16.0, 12.0, 19.0, 17.0, 16.0, 22.0, 13.0, 10.0, 28.0];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  static void _buildQuotationSheet(Excel excel, List<Quotation> quotations) {
    final sheet = excel['Quotation Tracker'];
    sheet.appendRow([
      _t('Quotation #'), _t('Date Issued'), _t('Valid Until'),
      _t('Customer Name'), _t('Customer Phone'), _t('Item / Description'),
      _t('Qty'), _t('Unit Price (GHS)'), _t('Subtotal (GHS)'),
      _t('Discount (%)'), _t('Discount Amt (GHS)'), _t('Net Amount (GHS)'),
      _t('VAT (GHS)'), _t('Total Quoted (GHS)'), _t('Status'),
      _t('Converted to Invoice #'), _t('Notes'),
    ]);

    final sorted = [...quotations]..sort((a, b) => a.date.compareTo(b.date));
    for (final quotation in sorted) {
      var firstRow = true;
      for (final item in quotation.items) {
        sheet.appendRow([
          _t(firstRow ? quotation.number : ''),
          _t(firstRow ? fmtDate(quotation.date) : ''),
          _t(firstRow ? fmtDate(quotation.validUntil) : ''),
          _t(firstRow ? quotation.customerName : ''),
          _t(firstRow ? quotation.customerPhone : ''),
          _t(item.description),
          _i(item.qty),
          _d(item.unitPrice),
          _d(item.subtotal),
          _d(item.discountPercent),
          _d(item.discountAmount),
          _d(item.netAmount),
          _d(item.vatAmount(quotation.vatRate)),
          _d(item.totalInclVat(quotation.vatRate)),
          _t(firstRow ? quotation.displayStatus : ''),
          _t(firstRow ? (quotation.convertedInvoiceNumber ?? '') : ''),
          _t(firstRow ? quotation.notes : ''),
        ]);
        firstRow = false;
      }
    }

    const widths = [13.0, 13.0, 13.0, 20.0, 16.0, 32.0, 6.0, 16.0, 15.0, 12.0, 17.0, 16.0, 12.0, 17.0, 12.0, 21.0, 28.0];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  static void _buildProductSheet(Excel excel, List<Product> products) {
    final sheet = excel['Product Catalog'];
    sheet.appendRow([
      _t('Product Code'), _t('Product Name'), _t('Category'),
      _t('Cost Price (GHS)'), _t('Selling Price (GHS)'), _t('Markup (%)'),
      _t('Stock Qty'), _t('Reorder Level'), _t('Supplier'), _t('Notes'),
    ]);
    for (final product in products) {
      sheet.appendRow([
        _t(product.code),
        _t(product.name),
        _t(product.category),
        _d(product.costPrice),
        _d(product.sellingPrice),
        _d(product.markupPercent),
        _i(product.stockQty),
        _i(product.reorderLevel),
        _t(product.supplier),
        _t(product.notes),
      ]);
    }
    const widths = [13.0, 34.0, 18.0, 16.0, 18.0, 12.0, 10.0, 14.0, 24.0, 22.0];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  static void _buildCustomerSheet(
    Excel excel,
    List<Customer> customers,
    Map<int, double> totals,
  ) {
    final sheet = excel['Customer List'];
    sheet.appendRow([
      _t('Customer ID'), _t('Full Name'), _t('Phone'), _t('Email'),
      _t('Location / Area'), _t('Customer Type'), _t('First Recorded'),
      _t('Total Purchases (GHS)'), _t('Notes'),
    ]);
    for (final customer in customers) {
      sheet.appendRow([
        _t('CUST-${(customer.id ?? 0).toString().padLeft(3, '0')}'),
        _t(customer.name),
        _t(customer.phone),
        _t(customer.email),
        _t(customer.location),
        _t(customer.type),
        _t(fmtDate(customer.createdAt)),
        _d(totals[customer.id] ?? 0),
        _t(customer.notes),
      ]);
    }
    const widths = [13.0, 22.0, 15.0, 28.0, 22.0, 14.0, 15.0, 21.0, 28.0];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }

  static void _buildMonthlySummary(
    Excel excel,
    List<Invoice> invoices,
    List<Quotation> quotations,
  ) {
    final sheet = excel['Monthly Summary'];
    final year = DateTime.now().year;
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];

    sheet.appendRow([_t('MONTHLY REVENUE SUMMARY — $year')]);
    sheet.appendRow([_t('All amounts in GHS')]);
    sheet.appendRow([_t('')]);
    sheet.appendRow([
      _t('Month'), _t('Invoices Issued'), _t('Quotations Sent'),
      _t('Total Revenue (GHS)'), _t('VAT (GHS)'), _t('Amt Collected (GHS)'),
      _t('Outstanding (GHS)'),
    ]);

    var totalInvoices = 0;
    var totalQuotes = 0;
    var totalRevenue = 0.0;
    var totalVat = 0.0;
    var totalCollected = 0.0;
    var totalOutstanding = 0.0;

    for (var month = 1; month <= 12; month++) {
      final monthInvoices = invoices
          .where((i) => i.date.year == year && i.date.month == month)
          .toList();
      final monthQuotes = quotations
          .where((q) => q.date.year == year && q.date.month == month)
          .length;
      final revenue =
          monthInvoices.fold(0.0, (sum, i) => sum + i.total);
      final vat = monthInvoices.fold(0.0, (sum, i) => sum + i.vatTotal);
      final collected =
          monthInvoices.fold(0.0, (sum, i) => sum + i.amountPaid);
      final outstanding =
          monthInvoices.fold(0.0, (sum, i) => sum + i.balanceDue);

      totalInvoices += monthInvoices.length;
      totalQuotes += monthQuotes;
      totalRevenue += revenue;
      totalVat += vat;
      totalCollected += collected;
      totalOutstanding += outstanding;

      sheet.appendRow([
        _t('${monthNames[month - 1]} $year'),
        _i(monthInvoices.length),
        _i(monthQuotes),
        _d(revenue),
        _d(vat),
        _d(collected),
        _d(outstanding),
      ]);
    }

    sheet.appendRow([_t('')]);
    sheet.appendRow([
      _t('YEAR TOTAL'),
      _i(totalInvoices),
      _i(totalQuotes),
      _d(totalRevenue),
      _d(totalVat),
      _d(totalCollected),
      _d(totalOutstanding),
    ]);
    sheet.appendRow([_t('')]);
    sheet.appendRow([_t('KEY PERFORMANCE INDICATORS')]);
    sheet.appendRow([
      _t('Average Invoice Value (GHS):'),
      _d(totalInvoices > 0 ? totalRevenue / totalInvoices : 0),
    ]);
    sheet.appendRow([_t('Total VAT Payable to GRA (GHS):'), _d(totalVat)]);
    sheet.appendRow([
      _t('Collection Rate (%):'),
      _d(totalRevenue > 0 ? totalCollected / totalRevenue * 100 : 0),
    ]);

    const widths = [24.0, 18.0, 18.0, 21.0, 16.0, 21.0, 20.0];
    for (var i = 0; i < widths.length; i++) {
      sheet.setColumnWidth(i, widths[i]);
    }
  }
}
