# synced_data_table

A lightweight, scroll-synced `DataTable` with a fixed header, overflow-aware scrollbars, and built-in sort handling.

## Features
- Fixed header row with independently scrolling body
- Linked horizontal scrolling between header and body
- Horizontal scrollbar appears only when content actually overflows
- Optional sort handling with indicator icons
- Configurable column width, row height, and colors

## Installation
Add to your `pubspec.yaml`:

```yaml
dependencies:
  synced_data_table: ^0.1.2
```

## Usage

```dart
SyncedDataTable(
  columns: const [
    DataColumn(label: Text('Name')),
    DataColumn(label: Text('Age')),
  ],
  rows: const [
    DataRow(cells: [DataCell(Text('Alice')), DataCell(Text('28'))]),
    DataRow(cells: [DataCell(Text('Bob')), DataCell(Text('34'))]),
  ],
  minTableWidth: 600,
  nonSortableColumns: const {1},
  customColumnWidths: const {
    0: 220,
    1: 120,
  },
  onSort: (index, ascending) {
    // sort your data and call setState in your parent
  },
)
```

## Parameters
- `columns` / `rows`: standard Flutter `DataTable` columns and rows.
- `minTableWidth`: ensures a minimum width before horizontal scrolling.
- `minColumnWidth`: minimum column width (default `150`).
- `columnSpacing`: space between columns (default `35`).
- `nonSortableColumns`: disables sort UI for selected columns.
- `customColumnWidths`: overrides widths for specific columns.
- `headerColor`: background for the header.
- `rowColorEven` / `rowColorOdd`: alternating row colors.
- `onSort`: optional callback with sort column and direction.

## Example
See `example/` for a runnable demo.

## License
MIT
