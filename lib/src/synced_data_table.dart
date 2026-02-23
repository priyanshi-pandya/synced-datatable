import 'dart:math';
import 'package:flutter/material.dart';
import 'package:linked_scroll_controller/linked_scroll_controller.dart';

class SyncedDataTable extends StatefulWidget {
  const SyncedDataTable({
    super.key,
    required this.rows,
    required this.columns,
    this.minTableWidth,
    this.minColumnWidth = 150,
    this.columnSpacing = 35,
    this.headerColor,
    this.rowColorEven,
    this.rowColorOdd,
    this.headerTextStyle,
    this.dataTextStyle,
    this.borderColor,
    this.dividerColor,
    this.rowMinHeight = 48,
    this.rowMaxHeight,
    this.onSort,
    this.horizontalPadding = 0,
  });

  final List<DataRow> rows;
  final List<DataColumn> columns;

  /// Ensures a minimum width for the table before horizontal scrolling.
  final double? minTableWidth;

  /// Minimum width for each column.
  final double minColumnWidth;

  /// Spacing between columns.
  final double columnSpacing;

  /// Header background color.
  final Color? headerColor;

  /// Row background for even indices.
  final Color? rowColorEven;

  /// Row background for odd indices.
  final Color? rowColorOdd;

  /// Header text style.
  final TextStyle? headerTextStyle;

  /// Data text style.
  final TextStyle? dataTextStyle;

  /// Border color for the table outline.
  final Color? borderColor;

  /// Divider color between columns/rows.
  final Color? dividerColor;

  /// Minimum row height.
  final double rowMinHeight;

  /// Maximum row height.
  final double? rowMaxHeight;

  /// Sorting callback.
  final void Function(int columnIndex, bool ascending)? onSort;

  /// Extra horizontal padding to subtract from the available width.
  final double horizontalPadding;

  @override
  State<SyncedDataTable> createState() => _SyncedDataTableState();
}

class _SyncedDataTableState extends State<SyncedDataTable> {
  late LinkedScrollControllerGroup _horizontalControllers;
  late ScrollController _headerScrollController;
  late ScrollController _bodyScrollController;
  final ScrollController _verticalScrollController = ScrollController();

  int? _sortColumnIndex;
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    _horizontalControllers = LinkedScrollControllerGroup();
    _headerScrollController = _horizontalControllers.addAndGet();
    _bodyScrollController = _horizontalControllers.addAndGet();
  }

  @override
  void dispose() {
    _headerScrollController.dispose();
    _bodyScrollController.dispose();
    _verticalScrollController.dispose();
    super.dispose();
  }

  void _handleSort(int columnIndex) {
    setState(() {
      if (_sortColumnIndex == columnIndex) {
        _sortAscending = !_sortAscending;
      } else {
        _sortColumnIndex = columnIndex;
        _sortAscending = true;
      }
    });

    widget.onSort?.call(columnIndex, _sortAscending);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final paddingOffset = widget.horizontalPadding;
        final availableWidth = constraints.maxWidth - paddingOffset;

        final double tableWidth = max(
          widget.minTableWidth ?? 0,
          max(availableWidth, 0),
        );

        final columnCount = widget.columns.length;
        final totalSpacing = max(0, columnCount - 1) * widget.columnSpacing;
        final requiredWidth =
            (columnCount * widget.minColumnWidth) + totalSpacing;

        final double effectiveTableWidth = max(tableWidth, requiredWidth);
        final columnWidth = max(
          widget.minColumnWidth,
          (effectiveTableWidth - totalSpacing) / columnCount,
        );

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        final headerBackground =
            widget.headerColor ?? colorScheme.surfaceVariant;
        final borderColor = widget.borderColor ?? colorScheme.outline;
        final dividerColor = widget.dividerColor ?? colorScheme.outlineVariant;

        final rowEven = widget.rowColorEven ?? colorScheme.surface;
        final rowOdd = widget.rowColorOdd ?? colorScheme.surfaceVariant;

        final headerStyle = widget.headerTextStyle ??
            theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            );
        final dataStyle = widget.dataTextStyle ?? theme.textTheme.bodyMedium;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Scrollbar(
              controller: _headerScrollController,
              thickness: 0,
              child: SingleChildScrollView(
                controller: _headerScrollController,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: effectiveTableWidth),
                  child: Theme(
                    data: theme.copyWith(
                      dividerColor: Colors.transparent,
                      dataTableTheme: const DataTableThemeData(
                        dividerThickness: 0,
                      ),
                    ),
                    child: DataTable(
                      headingRowHeight: 46,
                      columnSpacing: widget.columnSpacing,
                      dataRowMinHeight: 0,
                      dataRowMaxHeight: 0,
                      showCheckboxColumn: false,
                      headingRowColor:
                          MaterialStateProperty.all(headerBackground),
                      headingTextStyle: headerStyle,
                      border: TableBorder(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                        top: BorderSide.none,
                        bottom: BorderSide.none,
                        left: BorderSide.none,
                        right: BorderSide.none,
                        horizontalInside: BorderSide.none,
                        verticalInside: BorderSide(color: dividerColor),
                      ),
                      columns: widget.columns.asMap().entries.map((entry) {
                        final index = entry.key;
                        final column = entry.value;

                        return DataColumn(
                          label: InkWell(
                            onTap: widget.onSort == null
                                ? null
                                : () => _handleSort(index),
                            child: SizedBox(
                              width: columnWidth,
                              child: Row(
                                children: [
                                  Expanded(child: column.label),
                                  if (widget.onSort != null)
                                    Icon(
                                      _sortColumnIndex == index
                                          ? (_sortAscending
                                              ? Icons.arrow_upward
                                              : Icons.arrow_downward)
                                          : Icons.unfold_more,
                                      size: 14,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          numeric: column.numeric,
                          tooltip: column.tooltip,
                          onSort: column.onSort,
                        );
                      }).toList(),
                      rows: const [],
                    ),
                  ),
                ),
              ),
            ),
            Flexible(
              child: Scrollbar(
                controller: _bodyScrollController,
                child: Scrollbar(
                  controller: _verticalScrollController,
                  notificationPredicate: (notif) => notif.depth == 1,
                  child: SingleChildScrollView(
                    controller: _bodyScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: SingleChildScrollView(
                      controller: _verticalScrollController,
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minWidth: effectiveTableWidth),
                        child: DataTable(
                          headingRowHeight: 0,
                          columnSpacing: widget.columnSpacing,
                          dataRowMinHeight: widget.rowMinHeight,
                          dataRowMaxHeight: widget.rowMaxHeight,
                          showCheckboxColumn: false,
                          dataTextStyle: dataStyle,
                          border: TableBorder(
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(4),
                              bottomRight: Radius.circular(4),
                            ),
                            top: BorderSide.none,
                            // bottom: BorderSide(color: borderColor),
                            // left: BorderSide(color: borderColor),
                            // right: BorderSide(color: borderColor),
                            horizontalInside: BorderSide(color: dividerColor),
                            verticalInside: BorderSide(color: dividerColor),
                          ),
                          columns: widget.columns
                              .map(
                                (e) => DataColumn(
                                  label: SizedBox(width: columnWidth),
                                  numeric: e.numeric,
                                ),
                              )
                              .toList(),
                          rows: widget.rows.asMap().entries.map((entry) {
                            final index = entry.key;
                            final row = entry.value;
                            final rowColor = index.isEven ? rowEven : rowOdd;

                            return DataRow(
                              cells: row.cells.map((cell) {
                                return DataCell(
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 5,
                                    ),
                                    child: SizedBox(
                                      width: columnWidth,
                                      child: cell.child,
                                    ),
                                  ),
                                  placeholder: cell.placeholder,
                                  showEditIcon: cell.showEditIcon,
                                  onTap: cell.onTap,
                                  onLongPress: cell.onLongPress,
                                  onDoubleTap: cell.onDoubleTap,
                                  onTapCancel: cell.onTapCancel,
                                  onTapDown: cell.onTapDown,
                                );
                              }).toList(),
                              key: row.key,
                              onSelectChanged: row.onSelectChanged,
                              selected: row.selected,
                              color: MaterialStateProperty.all(rowColor),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
