import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/errors/failure.dart';
import '../../data/models/detection_history.dart';
import '../providers/detection_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _items = <DetectionHistoryItem>[];
  final _scrollController = ScrollController();
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !_loading &&
          _hasMore) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMore() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await ref.read(getDetectionHistoryProvider)(page: _page);
      if (!mounted) return;

      setState(() {
        _items.addAll(result.items);
        _page++;
        _hasMore = _page <= result.totalPages;
        _loading = false;
      });
    } on Failure catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load history: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Detection History')),
      body: _items.isEmpty && _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _items.isEmpty
          ? Center(child: Text(_error!))
          : RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  _items.clear();
                  _page = 1;
                  _hasMore = true;
                });
                await _loadMore();
              },
              child: ListView.builder(
                controller: _scrollController,
                itemCount: _items.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= _items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final item = _items[index];
                  final label = item.topLabel ?? 'no objects';
                  final confidence = item.avgConfidence != null
                      ? '${(item.avgConfidence! * 100).toStringAsFixed(0)}%'
                      : '—';

                  return ListTile(
                    title: Text('$label ($confidence)'),
                    subtitle: Text(
                      '${dateFormat.format(item.timestamp.toLocal())}  •  '
                      '${item.objectCount} objects  •  ${item.modelName}',
                    ),
                    trailing: Text(
                      '${item.inferenceMs.toStringAsFixed(0)}ms',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  );
                },
              ),
            ),
    );
  }
}
