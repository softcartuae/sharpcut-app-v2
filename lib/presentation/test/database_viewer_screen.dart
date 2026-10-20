import 'package:flutter/material.dart';
import 'package:sharp_cut/core/database/database_helper.dart';

class DatabaseViewerScreen extends StatefulWidget {
  const DatabaseViewerScreen({super.key});

  @override
  State<DatabaseViewerScreen> createState() => _DatabaseViewerScreenState();
}

class _DatabaseViewerScreenState extends State<DatabaseViewerScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<String> _tables = [];
  String? _selectedTable;
  List<Map<String, dynamic>> _tableData = [];
  bool _isLoading = false;

  // Pagination fields
  int _currentPage = 1;
  final int _pageSize = 100;
  int _totalRows = 0;

  @override
  void initState() {
    super.initState();
    _fetchTables();
  }

  Future<void> _fetchTables() async {
    setState(() {
      _isLoading = true;
    });
    final tables = await _dbHelper.getTables();
    if (mounted) {
      setState(() {
        _tables = tables;
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchTableData(String tableName, {int page = 1}) async {
    setState(() {
      _isLoading = true;
      _selectedTable = tableName;
      _currentPage = page;
    });

    final totalCount = await _dbHelper.getTableCount(tableName);
    final offset = (page - 1) * _pageSize;
    final data = await _dbHelper.getTableData(
      tableName,
      limit: _pageSize,
      offset: offset,
    );

    if (mounted) {
      setState(() {
        _totalRows = totalCount;
        _tableData = data;
        _isLoading = false;
      });
    }
  }

  int get _totalPages {
    if (_totalRows == 0) return 1;
    return (_totalRows / _pageSize).ceil();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Database Viewer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (_selectedTable != null) {
                _fetchTableData(_selectedTable!, page: _currentPage);
              } else {
                _fetchTables();
              }
            },
          ),
        ],
      ),
      body: Row(
        children: [
          // Left Side: Table List
          Container(
            width: 250,
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: Colors.black)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.grey.shade100,
                  width: double.infinity,
                  child: const Text(
                    "Tables",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,  color: Colors.black,),
                  ),
                ),
                Expanded(
                  child: _isLoading && _tables.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.builder(
                          itemCount: _tables.length,
                          itemBuilder: (context, index) {
                            final table = _tables[index];
                            final isSelected = table == _selectedTable;
                            return ListTile(
                              title: Text(table),
                              selected: isSelected,
                              selectedTileColor: Colors.blue.shade50,
                              onTap: () => _fetchTableData(table, page: 1),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                    )
                                  : null,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          // Right Side: Data Table
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar with Data Info and Pagination Controls
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  color: Colors.black,
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Text(
                        _selectedTable != null
                            ? "Table: $_selectedTable ($_totalRows total rows)"
                            : "Select a table to view data",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (_selectedTable != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.first_page),
                              tooltip: 'First Page',
                              onPressed: _currentPage > 1
                                  ? () => _fetchTableData(_selectedTable!, page: 1)
                                  : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_left),
                              tooltip: 'Previous Page',
                              onPressed: _currentPage > 1
                                  ? () => _fetchTableData(
                                        _selectedTable!,
                                        page: _currentPage - 1,
                                      )
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                              ),
                              child: Text(
                                "Page $_currentPage of $_totalPages",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right),
                              tooltip: 'Next Page',
                              onPressed: _currentPage < _totalPages
                                  ? () => _fetchTableData(
                                        _selectedTable!,
                                        page: _currentPage + 1,
                                      )
                                  : null,
                            ),
                            IconButton(
                              icon: const Icon(Icons.last_page),
                              tooltip: 'Last Page',
                              onPressed: _currentPage < _totalPages
                                  ? () => _fetchTableData(
                                        _selectedTable!,
                                        page: _totalPages,
                                      )
                                  : null,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                // Table Content area
                Expanded(
                  child: _isLoading && _selectedTable != null
                      ? const Center(child: CircularProgressIndicator())
                      : _selectedTable == null
                      ? const Center(child: Text("No table selected"))
                      : _tableData.isEmpty
                      ? const Center(child: Text("No data in this table"))
                      : SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columns: _tableData.first.keys
                                  .map((key) => DataColumn(label: Text(key)))
                                  .toList(),
                              rows: _tableData.map((row) {
                                return DataRow(
                                  cells: row.values
                                      .map(
                                        (value) => DataCell(
                                          Text(value?.toString() ?? "NULL"),
                                        ),
                                      )
                                      .toList(),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
