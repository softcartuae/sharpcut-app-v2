import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharp_cut/core/database/database_helper.dart';
import 'package:sharp_cut/core/database/db_sanitizer.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper dbHelper;
  late Database db;
  late Directory tempDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    tempDir = await Directory.systemTemp.createTemp('sync_protection_test_');
    await databaseFactory.setDatabasesPath(tempDir.path);

    DbSanitizer.clearCache();
    dbHelper = DatabaseHelper();
    db = await dbHelper.database;

    await dbHelper.insertChairs([
      {
        'id': 1,
        'branch_id': 1,
        'name': 'Chair 1',
        'status': 1,
      },
    ]);
  });

  tearDownAll(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Phase 1: Protect local unsynced data during GET down-sync', () {
    test(
      'syncTransaction skips overwriting local unsynced paid invoice (matched by id)',
      () async {
        // 1. Initial synced unpaid invoice
        await dbHelper.syncTransaction(
          transactionData: {
            'id': 100,
            'branch_id': 1,
            'app_id': 10001,
            'cash_register_id': 12,
            'chair_id': 1,
            'user_id': 1,
            'customer_name': 'Walk-in Customer',
            'transaction_date': '20/07/2026 10:00 AM',
            'grand_total': 125.0,
            'tax_total': 0.0,
            'discount': 0.0,
            'round_off': 0.0,
            'final_total': 125.0,
            'invoice_no': 'INV/2026-2027/100',
            'status': 'completed',
            'payment_status': 'unpaid',
            'total_payment': 0.0,
            'is_synced': 1,
          },
          services: [
            {
              'id': 501,
              'service_id': 10,
              'quantity': 1,
              'rate': 125.0,
              'sub_total': 125.0,
              'amount_total': 125.0,
              'is_synced': 1,
            },
          ],
          payments: [],
        );

        // 2. Locally paid before next push (is_synced -> 0 + new payment row)
        await db.update(
          'transactions',
          {
            'payment_status': 'full',
            'total_payment': 125.0,
            'is_synced': 0,
          },
          where: 'id = ?',
          whereArgs: [100],
        );
        await db.insert('transaction_payments', {
          'branch_id': 1,
          'transaction_id': 100,
          'cash_register_id': 12,
          'payment_id': 900001,
          'collected_user_id': 1,
          'mode': 'cash',
          'amount': 125.0,
          'date': '20/07/2026 10:15 AM',
          'is_synced': 0,
        });

        // 3. GET sync arrives with stale unpaid server data
        await dbHelper.syncTransaction(
          transactionData: {
            'id': 100,
            'branch_id': 1,
            'app_id': 10001,
            'cash_register_id': 12,
            'chair_id': 1,
            'user_id': 1,
            'customer_name': 'Walk-in Customer',
            'transaction_date': '20/07/2026 10:00 AM',
            'grand_total': 125.0,
            'tax_total': 0.0,
            'discount': 0.0,
            'round_off': 0.0,
            'final_total': 125.0,
            'invoice_no': 'INV/2026-2027/100',
            'status': 'completed',
            'payment_status': 'unpaid',
            'total_payment': 0.0,
            'is_synced': 1,
          },
          services: [
            {
              'id': 501,
              'service_id': 10,
              'quantity': 1,
              'rate': 125.0,
              'sub_total': 125.0,
              'amount_total': 125.0,
              'is_synced': 1,
            },
          ],
          payments: [],
        );

        // 4. Local paid data and payment row must remain intact
        final rows = await db.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [100],
        );
        expect(rows.length, 1);
        expect(rows.first['payment_status'], 'full');
        expect(rows.first['total_payment'], 125.0);
        expect(rows.first['is_synced'], 0);

        final payments = await dbHelper.getTransactionPayments(100);
        expect(payments.length, 1);
        expect(payments.first['amount'], 125.0);
        expect(payments.first['mode'], 'cash');
      },
    );

    test(
      'syncTransaction skips overwriting local unsynced invoice matched by app_id with different server id',
      () async {
        // Local offline transaction with local id = 500, app_id = 20002, is_synced = 0
        await db.insert('transactions', {
          'id': 500,
          'branch_id': 1,
          'app_id': 20002,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Offline Customer',
          'transaction_date': '20/07/2026 11:00 AM',
          'grand_total': 50.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 50.0,
          'status': 'completed',
          'payment_status': 'full',
          'total_payment': 50.0,
          'is_synced': 0,
        });

        // Stale server record arrives with server id = 999 and same app_id = 20002
        await dbHelper.syncTransaction(
          transactionData: {
            'id': 999,
            'branch_id': 1,
            'app_id': 20002,
            'cash_register_id': 12,
            'chair_id': 1,
            'user_id': 1,
            'customer_name': 'Offline Customer',
            'transaction_date': '20/07/2026 11:00 AM',
            'grand_total': 50.0,
            'tax_total': 0.0,
            'discount': 0.0,
            'round_off': 0.0,
            'final_total': 50.0,
            'status': 'completed',
            'payment_status': 'unpaid',
            'total_payment': 0.0,
            'is_synced': 1,
          },
          services: [],
          payments: [],
        );

        final byAppId = await db.query(
          'transactions',
          where: 'app_id = ?',
          whereArgs: [20002],
        );
        expect(byAppId.length, 1);
        expect(byAppId.first['id'], 500);
        expect(byAppId.first['payment_status'], 'full');
        expect(byAppId.first['is_synced'], 0);
      },
    );

    test(
      'syncTransaction updates local row normally when local row is already synced (is_synced == 1)',
      () async {
        await dbHelper.syncTransaction(
          transactionData: {
            'id': 101,
            'branch_id': 1,
            'app_id': 30003,
            'cash_register_id': 12,
            'chair_id': 1,
            'user_id': 1,
            'customer_name': 'Synced Customer',
            'transaction_date': '20/07/2026 12:00 PM',
            'grand_total': 80.0,
            'tax_total': 0.0,
            'discount': 0.0,
            'round_off': 0.0,
            'final_total': 80.0,
            'status': 'completed',
            'payment_status': 'unpaid',
            'total_payment': 0.0,
            'is_synced': 1,
          },
          services: [],
          payments: [],
        );

        // Server now reports it as paid from another device
        await dbHelper.syncTransaction(
          transactionData: {
            'id': 101,
            'branch_id': 1,
            'app_id': 30003,
            'cash_register_id': 12,
            'chair_id': 1,
            'user_id': 1,
            'customer_name': 'Synced Customer',
            'transaction_date': '20/07/2026 12:00 PM',
            'grand_total': 80.0,
            'tax_total': 0.0,
            'discount': 0.0,
            'round_off': 0.0,
            'final_total': 80.0,
            'status': 'completed',
            'payment_status': 'full',
            'total_payment': 80.0,
            'is_synced': 1,
          },
          services: [],
          payments: [
            {
              'id': 701,
              'branch_id': 1,
              'cash_register_id': 12,
              'collected_user_id': 1,
              'mode': 'card',
              'amount': 80.0,
              'date': '20/07/2026 12:10 PM',
              'is_synced': 1,
            },
          ],
        );

        final rows = await db.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [101],
        );
        expect(rows.length, 1);
        expect(rows.first['payment_status'], 'full');
        expect(rows.first['total_payment'], 80.0);
        expect(rows.first['is_synced'], 1);

        final payments = await dbHelper.getTransactionPayments(101);
        expect(payments.length, 1);
        expect(payments.first['mode'], 'card');
      },
    );

    test(
      'syncCashRegister skips overwriting local unsynced register (by id or cash_register_id)',
      () async {
        // Local unsynced register
        await dbHelper.openCashRegister({
          'id': 40,
          'branch_id': 1,
          'cash_register_id': 40001,
          'opened_by': 1,
          'opened_by_type': 'staff',
          'opening_amount': 250.0,
          'opened_at': '20/07/2026 09:00 AM',
          'is_synced': 0,
        });

        // Stale server data arrives with different opening_amount
        await dbHelper.syncCashRegister({
          'id': 90,
          'branch_id': 1,
          'cash_register_id': 40001,
          'opened_by': 1,
          'opened_by_type': 'staff',
          'opening_amount': 100.0,
          'opened_at': '20/07/2026 09:00 AM',
          'is_synced': 1,
        });

        final rows = await db.query(
          'cash_registers',
          where: 'cash_register_id = ?',
          whereArgs: [40001],
        );
        expect(rows.length, 1);
        expect(rows.first['id'], 40);
        expect(rows.first['opening_amount'], 250.0);
        expect(rows.first['is_synced'], 0);
      },
    );

    test(
      'syncCashRegister updates local register when local row is already synced (is_synced == 1)',
      () async {
        await dbHelper.syncCashRegister({
          'id': 41,
          'branch_id': 1,
          'cash_register_id': 41001,
          'opened_by': 1,
          'opened_by_type': 'staff',
          'opening_amount': 100.0,
          'opened_at': '20/07/2026 09:00 AM',
          'is_synced': 1,
        });

        await dbHelper.syncCashRegister({
          'id': 41,
          'branch_id': 1,
          'cash_register_id': 41001,
          'opened_by': 1,
          'opened_by_type': 'staff',
          'opening_amount': 100.0,
          'closing_amount': 500.0,
          'opened_at': '20/07/2026 09:00 AM',
          'closed_at': '20/07/2026 09:00 PM',
          'is_synced': 1,
        });

        final rows = await db.query(
          'cash_registers',
          where: 'id = ?',
          whereArgs: [41],
        );
        expect(rows.length, 1);
        expect(rows.first['closing_amount'], 500.0);
        expect(rows.first['closed_at'], '20/07/2026 09:00 PM');
      },
    );
  });

  group('Phase 3: Reconcile local id vs server id via app_id / cash_register_id', () {
    test(
      'syncTransaction reconciles synced offline transaction to server id without duplicating',
      () async {
        // 1. Offline transaction pushed to server (local id = 600, app_id = 60001, is_synced = 1)
        await db.insert('transactions', {
          'id': 600,
          'branch_id': 1,
          'app_id': 60001,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Offline Push Customer',
          'transaction_date': '20/07/2026 01:00 PM',
          'grand_total': 100.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 100.0,
          'status': 'completed',
          'payment_status': 'full',
          'total_payment': 100.0,
          'is_synced': 1,
        });
        await db.insert('transaction_services', {
          'transaction_id': 600,
          'service_id': 10,
          'quantity': 1,
          'rate': 100.0,
          'sub_total': 100.0,
          'amount_total': 100.0,
          'is_synced': 1,
        });
        await db.insert('transaction_payments', {
          'branch_id': 1,
          'transaction_id': 600,
          'cash_register_id': 12,
          'mode': 'cash',
          'amount': 100.0,
          'date': '20/07/2026 01:05 PM',
          'is_synced': 1,
        });

        // 2. GET sync pulls the same transaction back with server id = 888
        await dbHelper.syncTransaction(
          transactionData: {
            'id': 888,
            'branch_id': 1,
            'app_id': 60001,
            'cash_register_id': 12,
            'chair_id': 1,
            'user_id': 1,
            'customer_name': 'Offline Push Customer',
            'transaction_date': '20/07/2026 01:00 PM',
            'grand_total': 100.0,
            'tax_total': 0.0,
            'discount': 0.0,
            'round_off': 0.0,
            'final_total': 100.0,
            'status': 'completed',
            'payment_status': 'full',
            'total_payment': 100.0,
            'is_synced': 1,
          },
          services: [
            {
              'id': 8881,
              'service_id': 10,
              'quantity': 1,
              'rate': 100.0,
              'sub_total': 100.0,
              'amount_total': 100.0,
              'is_synced': 1,
            },
          ],
          payments: [
            {
              'id': 8882,
              'branch_id': 1,
              'cash_register_id': 12,
              'collected_user_id': 1,
              'mode': 'cash',
              'amount': 100.0,
              'date': '20/07/2026 01:05 PM',
              'is_synced': 1,
            },
          ],
        );

        // Only 1 row for app_id = 60001, now with server id = 888
        final byAppId = await db.query(
          'transactions',
          where: 'app_id = ?',
          whereArgs: [60001],
        );
        expect(byAppId.length, 1);
        expect(byAppId.first['id'], 888);

        // Old local child rows are cleaned up
        expect(await dbHelper.getTransactionServices(600), isEmpty);
        expect(await dbHelper.getTransactionPayments(600), isEmpty);

        // New server child rows exist under server id = 888
        expect((await dbHelper.getTransactionServices(888)).length, 1);
        expect((await dbHelper.getTransactionPayments(888)).length, 1);
      },
    );

    test(
      'syncCashRegister reconciles synced local register to server id and remaps transaction/payment references',
      () async {
        // 1. Offline register pushed to server (local id = 70, cash_register_id = 70001, is_synced = 1)
        await dbHelper.openCashRegister({
          'id': 70,
          'branch_id': 1,
          'cash_register_id': 70001,
          'opened_by': 1,
          'opened_by_type': 'staff',
          'opening_amount': 300.0,
          'opened_at': '20/07/2026 09:00 AM',
          'is_synced': 1,
        });

        // A transaction and payment referencing local register id = 70
        await db.insert('transactions', {
          'id': 601,
          'branch_id': 1,
          'app_id': 60002,
          'cash_register_id': 70,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Register Ref Customer',
          'transaction_date': '20/07/2026 02:00 PM',
          'grand_total': 60.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 60.0,
          'status': 'completed',
          'payment_status': 'full',
          'total_payment': 60.0,
          'is_synced': 1,
        });
        await db.insert('transaction_payments', {
          'branch_id': 1,
          'transaction_id': 601,
          'cash_register_id': 70,
          'mode': 'cash',
          'amount': 60.0,
          'date': '20/07/2026 02:05 PM',
          'is_synced': 1,
        });

        // 2. GET sync pulls the register back with server id = 777
        await dbHelper.syncCashRegister({
          'id': 777,
          'branch_id': 1,
          'cash_register_id': 70001,
          'opened_by': 1,
          'opened_by_type': 'staff',
          'opening_amount': 300.0,
          'opened_at': '20/07/2026 09:00 AM',
          'is_synced': 1,
        });

        // Only 1 register row for cash_register_id = 70001, now with server id = 777
        final registers = await db.query(
          'cash_registers',
          where: 'cash_register_id = ?',
          whereArgs: [70001],
        );
        expect(registers.length, 1);
        expect(registers.first['id'], 777);

        // Transaction and payment cash_register_id references were remapped to 777
        final txns = await db.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [601],
        );
        expect(txns.first['cash_register_id'], 777);

        final payments = await dbHelper.getTransactionPayments(601);
        expect(payments.first['cash_register_id'], 777);
      },
    );
  });

  group('Phase 4: In-flight edit protection during POST sync', () {
    test(
      'markTransactionsAsSynced keeps is_synced = 0 if transaction was modified locally while POST was in flight',
      () async {
        // 1. Unsynced unpaid transaction read for POST batch at T1
        await db.insert('transactions', {
          'id': 700,
          'branch_id': 1,
          'app_id': 70001,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'In-flight Customer',
          'transaction_date': '20/07/2026 03:00 PM',
          'grand_total': 90.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 90.0,
          'status': 'completed',
          'payment_status': 'unpaid',
          'total_payment': 0.0,
          'updated_at': '20/07/2026 03:00 PM',
          'is_synced': 0,
        });

        // Unmodified sibling transaction in same batch
        await db.insert('transactions', {
          'id': 701,
          'branch_id': 1,
          'app_id': 70002,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Unmodified Customer',
          'transaction_date': '20/07/2026 03:00 PM',
          'grand_total': 40.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 40.0,
          'status': 'completed',
          'payment_status': 'full',
          'total_payment': 40.0,
          'updated_at': '20/07/2026 03:00 PM',
          'is_synced': 0,
        });

        // 2. While POST is in flight, user pays transaction 700 locally (updated_at changes)
        await db.update(
          'transactions',
          {
            'payment_status': 'full',
            'total_payment': 90.0,
            'updated_at': '20/07/2026 03:01 PM',
            'is_synced': 0,
          },
          where: 'id = ?',
          whereArgs: [700],
        );

        // 3. POST succeeds for the T1 snapshot and calls markTransactionsAsSynced
        await dbHelper.markTransactionsAsSynced(
          [700, 701],
          expectedUpdatedAt: {
            700: '20/07/2026 03:00 PM',
            701: '20/07/2026 03:00 PM',
          },
        );

        // Transaction 700 was edited in-flight -> must remain is_synced = 0
        final row700 = await db.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [700],
        );
        expect(row700.first['is_synced'], 0);
        expect(row700.first['payment_status'], 'full');

        // Transaction 701 was untouched -> marked is_synced = 1
        final row701 = await db.query(
          'transactions',
          where: 'id = ?',
          whereArgs: [701],
        );
        expect(row701.first['is_synced'], 1);
      },
    );

    test(
      'getUnsyncedTransactions and isFullySynced include cancelled transactions but exclude pending',
      () async {
        // Insert a pending booking (should NOT be picked up for sync)
        await db.insert('transactions', {
          'id': 800,
          'branch_id': 1,
          'app_id': 80001,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Pending Customer',
          'transaction_date': '20/07/2026 04:00 PM',
          'grand_total': 0.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 0.0,
          'status': 'Pending',
          'is_synced': 0,
        });

        // Insert a booking and cancel it locally
        await db.insert('transactions', {
          'id': 801,
          'branch_id': 1,
          'app_id': 80002,
          'cash_register_id': 12,
          'chair_id': 1,
          'user_id': 1,
          'customer_name': 'Cancelled Customer',
          'transaction_date': '20/07/2026 04:05 PM',
          'grand_total': 50.0,
          'tax_total': 0.0,
          'discount': 0.0,
          'round_off': 0.0,
          'final_total': 50.0,
          'status': 'completed',
          'is_synced': 1,
        });
        await dbHelper.cancelBooking(801, 'Customer no-show');

        final unsynced = await dbHelper.getUnsyncedTransactions();
        final unsyncedIds = unsynced.map((t) => t['id']).toSet();

        expect(unsyncedIds.contains(801), isTrue);
        expect(unsyncedIds.contains(800), isFalse);
        expect(await dbHelper.isFullySynced(), isFalse);
      },
    );
  });
}
