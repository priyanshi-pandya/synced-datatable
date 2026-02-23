import 'package:flutter/material.dart';
import 'package:synced_data_table/synced_data_table.dart';

void main() {
  runApp(const DemoApp());
}

class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Synced Data Table Demo',
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: const DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  late List<List<String>> _data;
  int _sortColumnIndex = 0;
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    _data = List.generate(
      40,
      (i) => [
        'User ${i + 1}',
        (20 + (i % 15)).toString(),
        'Dept ${(i % 5) + 1}',
      ],
    );
  }

  void _sort(int columnIndex, bool ascending) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;

      _data.sort((a, b) {
        final lhs = a[columnIndex];
        final rhs = b[columnIndex];
        final comparison = lhs.compareTo(rhs);
        return ascending ? comparison : -comparison;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final columns = [
      const DataColumn(label: Text('Name')),
      const DataColumn(label: Text('Age')),
      const DataColumn(label: Text('Department')),
    ];

    final rows = _data
        .map(
          (row) => DataRow(
            cells: row.map((cell) => DataCell(Text(cell))).toList(),
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Synced Data Table'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SyncedDataTable(
          columns: columns,
          rows: rows,
          minTableWidth: 600,
          horizontalPadding: 40,
          onSort: _sort,
          headerColor: Theme.of(context).colorScheme.primaryContainer,
          rowColorEven: Theme.of(context).colorScheme.surface,
          rowColorOdd: Theme.of(context).colorScheme.surfaceVariant,
        ),
      ),
    );
  }
}
