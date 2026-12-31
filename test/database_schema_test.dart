import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sharp_cut/core/database/database_helper.dart';
import 'package:sharp_cut/core/database/db_sanitizer.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper dbHelper;
  late Database db;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final dbPath = join(await getDatabasesPath(), 'sharp_cut_offline.db');
    final file = File(dbPath);
    if (await file.exists()) {
      await file.delete();
    }

    DbSanitizer.clearCache();
    dbHelper = DatabaseHelper();
    db = await dbHelper.database;
  });

  Future<Set<String>> getColumns(String table) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.map((row) => row['name'] as String).toSet();
  }

  test('all branch-scoped tables include branch_id column', () async {
    const tablesWithBranchId = [
      'chairs',
      'service_categories',
      'services',
      'invoice_settings',
      'cash_registers',
      'transactions',
      'transaction_payments',
    ];

    for (final table in tablesWithBranchId) {
      final columns = await getColumns(table);
      expect(
        columns.contains('branch_id'),
        isTrue,
        reason: 'Table $table should have a branch_id column',
      );
    }
  });

  test('service_categories and services persist branch_id', () async {
    await dbHelper.insertServiceCategories([
      {
        'id': 1,
        'branch_id': 7,
        'name': 'Haircut',
        'description': 'Standard cuts',
        'status': 1,
        'created_at': '2026-07-20T06:00:00Z',
        'updated_at': '2026-07-20T06:00:00Z',
      },
    ]);

    await dbHelper.insertServices([
      {
        'id': 10,
        'branch_id': 7,
        'category_id': 1,
        'name': 'Classic Cut',
        'charge': 50.0,
        'status': 1,
      },
    ]);

    final services = await dbHelper.getServices(categoryId: 1);
    expect(services.length, 1);
    expect(services.first['branch_id'], 7);
  });

  test(
    'syncCashRegister and saveInvoiceSettings store branch_id and strip unknown columns',
    () async {
      await dbHelper.syncCashRegister({
        'id': 12,
        'branch_id': 1,
        'cash_register_id': 12001,
        'opened_by': 1,
        'opened_by_type': 'staff',
        'opening_amount': 100.0,
        'opened_at': '20/07/2026 09:00 AM',
        'is_synced': true,
        'unknown_backend_field': 'ignored',
      });

      final register = await dbHelper.getLastOpenCashRegister();
      expect(register, isNotNull);
      expect(register!['branch_id'], 1);
      expect(register['is_synced'], 1);

      await dbHelper.saveInvoiceSettings({
        'id': 1,
        'branch_id': 1,
        'invoice_prefix': 'INV',
        'financial_year': '2026-2027',
        'count': 23,
        'extra_setting_column': 'ignored',
      });

      final settings = await dbHelper.getInvoiceSettings();
      expect(settings, isNotNull);
      expect(settings!['branch_id'], 1);
      expect(settings['count'], 23);
    },
  );

  test(
    'syncTransaction persists branch_id and ignores extra API columns',
    () async {
      await dbHelper.insertChairs([
        {
          'id': 1,
          'branch_id': 1,
          'name': 'Chair 1',
          'status': 1,
        },
      ]);

      await dbHelper.syncTransaction(
        transactionData: {
          'id': 89,
          'branch_id': 1,
          'app_id': 1784530685067765776,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Walk-in Customer',
          'customer_number': null,
          'transaction_date': '20/07/2026 10:58 AM',
          'grand_total': 125.0,
          'before_vat': 0.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 125.0,
          'invoice_no': 'INV/2026-2027/23',
          'invoice_date': '20/07/2026',
          'status': 'Completed',
          'completed_at': null,
          'mode': null,
          'online_booking_id': null,
          'cancellation_reason': null,
          'is_updated': 0,
          'is_synced': 1,
          'created_at': '2026-07-20T06:58:05.000000Z',
          'updated_at': '2026-07-20T07:07:04.000000Z',
          'customer': null,
          'payment_status': 'unpaid',
          'total_payment': 0.0,
          'end_time': '11:07 AM',
          'grand_total_before': 125.0,
          'tax_total_before': 0.0,
          'final_total_before': 125.0,
        },
        services: [
          {
            'id': 201,
            'service_id': 10,
            'quantity': 1,
            'rate': 125.0,
            'sub_total': 125.0,
            'amount_total': 125.0,
            'is_synced': 1,
            'extra_service_col': 'ignored',
          },
        ],
        payments: [
          {
            'id': 301,
            'branch_id': 1,
            'cash_register_id': 12,
            'collected_user_id': 1,
            'mode': 'cash',
            'amount': 125.0,
            'date': '20/07/2026 11:07 AM',
            'is_synced': 1,
            'extra_payment_col': 'ignored',
          },
        ],
      );

      final rows = await db.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [89],
      );
      expect(rows.length, 1);
      expect(rows.first['branch_id'], 1);
      expect(rows.first['invoice_no'], 'INV/2026-2027/23');

      final payments = await dbHelper.getTransactionPayments(89);
      expect(payments.length, 1);
      expect(payments.first['branch_id'], 1);
    },
  );
}
