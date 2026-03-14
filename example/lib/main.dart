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
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B6EF3),
        useMaterial3: true,
      ),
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
  late final List<_Employee> _employees;
  late List<_Employee> _visibleEmployees;

  @override
  void initState() {
    super.initState();
    _employees = List.generate(
      12,
      (index) => _Employee(
        name: 'Employee ${index + 1}',
        role: index.isEven ? 'Product Designer' : 'Flutter Developer',
        location: ['Ahmedabad', 'Pune', 'Bengaluru'][index % 3],
        status: ['Active', 'On Leave', 'Probation'][index % 3],
      ),
    );
    _visibleEmployees = List.of(_employees);
  }

  void _sortRows(int columnIndex, bool ascending) {
    setState(() {
      _visibleEmployees.sort((a, b) {
        switch (columnIndex) {
          case 1:
            return _compareValues(a.role, b.role, ascending);
          case 2:
            return _compareValues(a.location, b.location, ascending);
          case 3:
            return _compareValues(a.status, b.status, ascending);
          case 0:
          default:
            return _compareEmployeeNames(a.name, b.name, ascending);
        }
      });
    });
  }

  int _compareValues(String left, String right, bool ascending) {
    final result = left.compareTo(right);
    return ascending ? result : -result;
  }

  int _compareEmployeeNames(String left, String right, bool ascending) {
    final leftNumber = _extractTrailingNumber(left);
    final rightNumber = _extractTrailingNumber(right);

    int result;
    if (leftNumber != null && rightNumber != null) {
      result = leftNumber.compareTo(rightNumber);
    } else {
      result = left.compareTo(right);
    }

    return ascending ? result : -result;
  }

  int? _extractTrailingNumber(String value) {
    final parts = value.split(' ');
    return int.tryParse(parts.isEmpty ? '' : parts.last);
  }

  @override
  Widget build(BuildContext context) {
    const columns = [
      DataColumn(label: Text('Name')),
      DataColumn(label: Text('Role')),
      DataColumn(label: Text('Location')),
      DataColumn(label: Text('Status')),
    ];

    final rows = _visibleEmployees
        .map(
          (employee) => DataRow(
            cells: [
              DataCell(Text(employee.name)),
              DataCell(Text(employee.role)),
              DataCell(Text(employee.location)),
              DataCell(_StatusChip(label: employee.status)),
            ],
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Synced Data Table'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Example with custom widths and non-sortable columns',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SyncedDataTable(
                columns: columns,
                rows: rows,
                minTableWidth: 760,
                customColumnWidths: const {
                  2: 200,
                  3: 400,
                },
                nonSortableColumns: const {3},
                onSort: _sortRows,
                headerColor: Theme.of(context).colorScheme.primaryContainer,
                rowColorEven: Theme.of(context).colorScheme.surface,
                rowColorOdd: Theme.of(context).colorScheme.surfaceContainerLow,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Employee {
  const _Employee({
    required this.name,
    required this.role,
    required this.location,
    required this.status,
  });

  final String name;
  final String role;
  final String location;
  final String status;
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color background;
    switch (label) {
      case 'Active':
        background = colorScheme.primaryContainer;
        break;
      case 'On Leave':
        background = colorScheme.tertiaryContainer;
        break;
      default:
        background = colorScheme.secondaryContainer;
        break;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label),
      ),
    );
  }
}
