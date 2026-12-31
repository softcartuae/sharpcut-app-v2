import 'dart:developer';
import 'package:sharp_cut/core/database/db_sanitizer.dart';
import 'package:sqflite/sqflite.dart';

class CashRegisterDao {
  final Future<Database> _dbFuture;

  CashRegisterDao(this._dbFuture);

  Future<void> openCashRegister(Map<String, dynamic> data) async {
    log("Opening cash register");
    final db = await _dbFuture;
    final filtered = await DbSanitizer.filterForTable(
      db,
      'cash_registers',
      data,
    );
    await db.insert('cash_registers', filtered);
    log("Cash register opened");
  }

  Future<void> syncCashRegister(Map<String, dynamic> data) async {
    // log("Syncing cash register ${data['id']}");
    final db = await _dbFuture;
    await db.transaction((txn) async {
      final id = data['id'];
      final cashRegisterId = data['cash_register_id'];

      // Protect local unsynced changes (matched by id or cash_register_id) from being overwritten by GET sync
      final List<Map<String, dynamic>> existingRows;
      if (cashRegisterId != null) {
        existingRows = await txn.query(
          'cash_registers',
          columns: ['id', 'cash_register_id', 'is_synced'],
          where: 'id = ? OR cash_register_id = ?',
          whereArgs: [id, cashRegisterId],
        );
      } else {
        existingRows = await txn.query(
          'cash_registers',
          columns: ['id', 'cash_register_id', 'is_synced'],
          where: 'id = ?',
          whereArgs: [id],
        );
      }

      final hasUnsyncedLocal = existingRows.any(
        (row) => (row['is_synced'] as num?)?.toInt() == 0,
      );
      if (hasUnsyncedLocal) {
        log(
          "Skipping down-sync for cash register $id (cash_register_id: $cashRegisterId): local unsynced changes exist.",
        );
        return;
      }

      // Reconcile any previously synced local row with the same cash_register_id but a different local id
      final staleLocalIds = existingRows
          .map((row) => (row['id'] as num?)?.toInt())
          .whereType<int>()
          .where((existingId) => existingId != id)
          .toList();

      for (final oldId in staleLocalIds) {
        await txn.delete(
          'cash_registers',
          where: 'id = ?',
          whereArgs: [oldId],
        );
      }

      final filtered = await DbSanitizer.filterForTable(
        txn,
        'cash_registers',
        data,
      );
      await txn.insert(
        'cash_registers',
        filtered,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      for (final oldId in staleLocalIds) {
        await txn.update(
          'transactions',
          {'cash_register_id': id},
          where: 'cash_register_id = ?',
          whereArgs: [oldId],
        );
        await txn.update(
          'transaction_payments',
          {'cash_register_id': id},
          where: 'cash_register_id = ?',
          whereArgs: [oldId],
        );
        log(
          "Reconciled local cash register id $oldId -> server id $id (cash_register_id: $cashRegisterId)",
        );
      }
    });
  }

  Future<void> closeCashRegister(int id, Map<String, dynamic> data) async {
    log("Closing cash register $id");
    final db = await _dbFuture;
    await db.update('cash_registers', data, where: 'id = ?', whereArgs: [id]);
    log("Cash register closed");
  }

  Future<Map<String, dynamic>?> getLastOpenSyncedCashRegister() async {
    log("Fetching last open synced cash register");
    final db = await _dbFuture;
    final result = await db.query(
      'cash_registers',
      where: 'is_synced = 1 AND closed_at IS NULL',
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<void> updateCashRegisterSyncStatus(int id, int isSynced) async {
    log("Updating cash register $id sync status to $isSynced");
    final db = await _dbFuture;
    await db.update(
      'cash_registers',
      {'is_synced': isSynced},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>?> getLatestRegisterID() async {
   log("Fetching last  cash register");
    final db = await _dbFuture;
    final result = await db.query(
      'cash_registers',
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getLastOpenCashRegister() async {
    log("Fetching last open cash register");
    final db = await _dbFuture;
    final result = await db.query(
      'cash_registers',
      where: 'closed_at IS NULL',
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getLastClosedCashRegister() async {
    log("Fetching last closed cash register");
    final db = await _dbFuture;
    final result = await db.query(
      'cash_registers',
      where: 'closed_at IS NOT NULL',
      orderBy: 'closed_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<Map<String, double>> calculateSalesTotal(int cashRegisterId) async {
    log("Calculating sales total for register $cashRegisterId");
    final db = await _dbFuture;

    final registerResult = await db.query(
      'cash_registers',
      where: 'id = ?',
      whereArgs: [cashRegisterId],
    );

    if (registerResult.isEmpty) return {'total_sales': 0.0, 'cash_total': 0.0};

    final register = registerResult.first;
    final openedAt = register['opened_at'] as String;

    // Query transaction_payments after openedAt, linked to transactions for cash_register_id
    final result = await db.rawQuery(
      '''
      SELECT 
        COUNT(DISTINCT tp.transaction_id) as count,
        SUM(tp.amount) as total_sales,
        SUM(CASE WHEN tp.mode = 'cash' THEN tp.amount ELSE 0 END) as cash_total
      FROM transaction_payments tp
      JOIN transactions t ON tp.transaction_id = t.id
      WHERE tp.date >= ? AND t.cash_register_id = ?
    ''',
      [openedAt, cashRegisterId],
    );

    double totalSales = 0.0;
    double cashTotal = 0.0;
    int count = 0;

    if (result.isNotEmpty) {
      totalSales = (result.first['total_sales'] as num?)?.toDouble() ?? 0.0;
      cashTotal = (result.first['cash_total'] as num?)?.toDouble() ?? 0.0;
      count = (result.first['count'] as num?)?.toInt() ?? 0;
    }

    return {
      'total_sales': totalSales,
      'cash_total': cashTotal,
      'count': count.toDouble(),
    };
  }

  /// Fetch all cash registers that haven't been synced to the server yet (is_synced = 0)
  Future<List<Map<String, dynamic>>> getUnsyncedCashRegisters() async {
    log("Fetching all unsynced cash registers");
    final db = await _dbFuture;
    return await db.query(
      'cash_registers',
      where: 'is_synced = 0',
      orderBy: 'created_at ASC',
    );
  }
}
