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
    this.nonSortableColumns = const {},
    this.customColumnWidths,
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

  /// Column indices that should not show sorting affordances.
  final Set<int> nonSortableColumns;

  /// Per-column width overrides keyed by column index.
  final Map<int, double>? customColumnWidths;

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

  double _calculateHeaderRowHeight({
    required BuildContext context,
    required double Function(int index) getColumnWidth,
    required TextStyle? headerStyle,
  }) {
    // Keep a sensible minimum while allowing multi-line header labels.
    var maxHeight = 56.0;
    final direction = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    for (var index = 0; index < widget.columns.length; index++) {
      final column = widget.columns[index];
      final labelText = _extractTextWidget(column.label);
      if (labelText == null) continue;

      final isSortable =
          widget.onSort != null && !widget.nonSortableColumns.contains(index);
      final iconSpace = isSortable ? 22.0 : 0.0;
      final maxTextWidth = max(getColumnWidth(index) - iconSpace, 0.0);
      final text = labelText.data ?? labelText.textSpan?.toPlainText();
      if (text == null || text.isEmpty) continue;

      final style = (headerStyle ?? const TextStyle()).merge(labelText.style);
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: textScaler,
        maxLines: labelText.maxLines,
      )..layout(maxWidth: maxTextWidth);

      final paddedHeight = painter.height + 16;
      if (paddedHeight > maxHeight) {
        maxHeight = paddedHeight;
      }
    }

    return maxHeight.ceilToDouble();
  }

  Text? _extractTextWidget(Widget widget) {
    if (widget is Text) return widget;
    if (widget is Container && widget.child != null) {
      return _extractTextWidget(widget.child!);
    }
    if (widget is ConstrainedBox && widget.child != null) {
      return _extractTextWidget(widget.child!);
    }
    if (widget is SizedBox && widget.child != null) {
      return _extractTextWidget(widget.child!);
    }
    if (widget is Padding && widget.child != null) {
      return _extractTextWidget(widget.child!);
    }
    if (widget is Align && widget.child != null) {
      return _extractTextWidget(widget.child!);
    }
    if (widget is Center && widget.child != null) {
      return _extractTextWidget(widget.child!);
    }
    return null;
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
        final customWidths = <int, double>{
          for (final entry
              in (widget.customColumnWidths ?? const <int, double>{}).entries)
            if (entry.key >= 0 && entry.key < columnCount && entry.value > 0)
              entry.key: entry.value,
        };
        final totalCustomWidth = customWidths.values.fold<double>(
          0,
          (sum, width) => sum + width,
        );
        final nonCustomColumnCount = columnCount - customWidths.length;
        final requiredWidth = widget.columns.asMap().entries.fold<double>(
              totalSpacing,
              (sum, entry) =>
                  sum + (customWidths[entry.key] ?? widget.minColumnWidth),
            );

        final double effectiveTableWidth = max(tableWidth, requiredWidth);
        final hasHorizontalOverflow = effectiveTableWidth > availableWidth;
        final remainingWidth = max(
          0,
          effectiveTableWidth - totalSpacing - totalCustomWidth,
        );
        final baseWidth = nonCustomColumnCount > 0
            ? remainingWidth / nonCustomColumnCount
            : 0.0;

        double getColumnWidth(int index) {
          return customWidths[index] ?? max(widget.minColumnWidth, baseWidth);
        }

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        final headerBackground =
            widget.headerColor ?? colorScheme.surfaceContainerHighest;
        final dividerColor = widget.dividerColor ?? colorScheme.outlineVariant;

        final rowEven = widget.rowColorEven ?? colorScheme.surface;
        final rowOdd =
            widget.rowColorOdd ?? colorScheme.surfaceContainerHighest;

        final headerStyle = widget.headerTextStyle ??
            theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            );
        final dataStyle = widget.dataTextStyle ?? theme.textTheme.bodyMedium;
        final headerRowHeight = _calculateHeaderRowHeight(
          context: context,
          getColumnWidth: getColumnWidth,
          headerStyle: headerStyle,
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasHorizontalOverflow)
              Scrollbar(
                controller: _headerScrollController,
                thickness: 0,
                child: SingleChildScrollView(
                  controller: _headerScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  child: SizedBox(
                    width: effectiveTableWidth,
                    child: Theme(
                      data: theme.copyWith(
                        dividerColor: Colors.transparent,
                        dataTableTheme: const DataTableThemeData(
                          dividerThickness: 0,
                        ),
                      ),
                      child: DataTable(
                        headingRowHeight: headerRowHeight,
                        columnSpacing: widget.columnSpacing,
                        dataRowMinHeight: 0,
                        dataRowMaxHeight: 0,
                        showCheckboxColumn: false,
                        headingRowColor:
                            WidgetStateProperty.all(headerBackground),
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
                          final isSortable = widget.onSort != null &&
                              !widget.nonSortableColumns.contains(index);

                          return DataColumn(
                            label: isSortable
                                ? InkWell(
                                    onTap: () => _handleSort(index),
                                    child: SizedBox(
                                      width: getColumnWidth(index),
                                      child: Row(
                                        children: [
                                          Expanded(child: column.label),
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
                                  )
                                : SizedBox(
                                    width: getColumnWidth(index),
                                    child: column.label,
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
              )
            else
              SizedBox(
                width: effectiveTableWidth,
                child: Theme(
                  data: theme.copyWith(
                    dividerColor: Colors.transparent,
                    dataTableTheme: const DataTableThemeData(
                      dividerThickness: 0,
                    ),
                  ),
                  child: DataTable(
                    headingRowHeight: headerRowHeight,
                    columnSpacing: widget.columnSpacing,
                    dataRowMinHeight: 0,
                    dataRowMaxHeight: 0,
                    showCheckboxColumn: false,
                    headingRowColor: WidgetStateProperty.all(headerBackground),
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
                      final isSortable = widget.onSort != null &&
                          !widget.nonSortableColumns.contains(index);

                      return DataColumn(
                        label: isSortable
                            ? InkWell(
                                onTap: () => _handleSort(index),
                                child: SizedBox(
                                  width: getColumnWidth(index),
                                  child: Row(
                                    children: [
                                      Expanded(child: column.label),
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
                              )
                            : SizedBox(
                                width: getColumnWidth(index),
                                child: column.label,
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
            Flexible(
              child: Scrollbar(
                controller: _verticalScrollController,
                notificationPredicate: (notif) => notif.depth == 0,
                child: (hasHorizontalOverflow
                    ? Scrollbar(
                        controller: _bodyScrollController,
                        child: SingleChildScrollView(
                          controller: _bodyScrollController,
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          child: SingleChildScrollView(
                            controller: _verticalScrollController,
                            physics: const ClampingScrollPhysics(),
                            child: SizedBox(
                              width: effectiveTableWidth,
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
                                  // horizontalInside:
                                  //     BorderSide(color: dividerColor),
                                  verticalInside:
                                      BorderSide(color: dividerColor),
                                ),
                                columns: widget.columns
                                    .asMap()
                                    .entries
                                    .map(
                                      (entry) => DataColumn(
                                        label: SizedBox(
                                          width: getColumnWidth(entry.key),
                                        ),
                                        numeric: entry.value.numeric,
                                      ),
                                    )
                                    .toList(),
                                rows: widget.rows.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final row = entry.value;
                                  final rowColor =
                                      index.isEven ? rowEven : rowOdd;

                                  return DataRow(
                                    cells:
                                        row.cells.asMap().entries.map((entry) {
                                      final cellIndex = entry.key;
                                      final cell = entry.value;
                                      return DataCell(
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 5,
                                          ),
                                          child: SizedBox(
                                            width: getColumnWidth(cellIndex),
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
                                    color: WidgetStateProperty.all(rowColor),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        controller: _verticalScrollController,
                        physics: const ClampingScrollPhysics(),
                        child: SizedBox(
                          width: effectiveTableWidth,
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
                              // horizontalInside: BorderSide(color: dividerColor),
                              verticalInside: BorderSide(color: dividerColor),
                            ),
                            columns: widget.columns
                                .asMap()
                                .entries
                                .map(
                                  (entry) => DataColumn(
                                    label: SizedBox(
                                      width: getColumnWidth(entry.key),
                                    ),
                                    numeric: entry.value.numeric,
                                  ),
                                )
                                .toList(),
                            rows: widget.rows.asMap().entries.map((entry) {
                              final index = entry.key;
                              final row = entry.value;
                              final rowColor = index.isEven ? rowEven : rowOdd;

                              return DataRow(
                                cells: row.cells.asMap().entries.map((entry) {
                                  final cellIndex = entry.key;
                                  final cell = entry.value;
                                  return DataCell(
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: SizedBox(
                                        width: getColumnWidth(cellIndex),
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
                                color: WidgetStateProperty.all(rowColor),
                              );
                            }).toList(),
                          ),
                        ),
                      )),
              ),
            ),
          ],
        );
      },
    );
  }
}
