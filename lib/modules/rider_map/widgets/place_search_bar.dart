import 'package:flutter/material.dart';
import '../../../data/models/place_search_result.dart';

/// Search bar for places with autocomplete results
class PlaceSearchBar extends StatefulWidget {
  final String initialQuery;
  final List<PlaceSearchResult> searchResults;
  final bool isLoading;
  final Function(String) onQueryChanged;
  final Function(String) onPlaceSelected;
  final VoidCallback onClearSearch;

  const PlaceSearchBar({
    super.key,
    required this.initialQuery,
    required this.searchResults,
    required this.isLoading,
    required this.onQueryChanged,
    required this.onPlaceSelected,
    required this.onClearSearch,
  });

  @override
  State<PlaceSearchBar> createState() => _PlaceSearchBarState();
}

class _PlaceSearchBarState extends State<PlaceSearchBar> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(PlaceSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update text field when query changes from map movement
    if (widget.initialQuery != oldWidget.initialQuery &&
        widget.initialQuery != _controller.text) {
      _controller.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Search input
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            decoration: InputDecoration(
              hintText: 'Search for a place',
              prefixIcon: widget.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const Icon(Icons.search),
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        widget.onClearSearch();
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            onChanged: widget.onQueryChanged,
          ),
        ),
        // Search results
        if (widget.searchResults.isNotEmpty && _focusNode.hasFocus)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: widget.searchResults.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final result = widget.searchResults[index];
                return ListTile(
                  leading: const Icon(Icons.place, color: Colors.grey),
                  title: Text(result.name),
                  subtitle: Text(
                    result.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    _focusNode.unfocus();
                    widget.onPlaceSelected(result.placeId);
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}
