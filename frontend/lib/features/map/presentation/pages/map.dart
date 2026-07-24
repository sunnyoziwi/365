import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/map_bloc.dart';
import '../bloc/map_event.dart';
import '../bloc/map_state.dart';
import 'package:frontend/core/common/widgets/map_widget.dart';

// =====================================================
// MAP PAGE — kết nối BLoC, bọc MapWidget
// =====================================================

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  @override
  void initState() {
    super.initState();
    context.read<MapBloc>().add(LoadMapItemsEvent('hanoi'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<MapBloc, MapState>(
        builder: (context, state) {
          if (state is MapLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is MapError) {
            return Center(child: Text(state.message));
          } else if (state is MapLoaded) {
            return Stack(
              children: [
                MapWidget(
                  items: state.items,
                  selectedItemId: state.highlightedItemId,
                  onClickItem: (item) =>
                      context.read<MapBloc>().add(HighlightMapItemEvent(item.id)),
                  onMapClick: () =>
                      context.read<MapBloc>().add(HighlightMapItemEvent('')),
                ),
                Positioned(
                  top: 50,
                  left: 16,
                  child: FloatingActionButton(
                    mini: true,
                    backgroundColor: Colors.white,
                    onPressed: () => Navigator.pop(context),
                    child: const Icon(Icons.arrow_back, color: Colors.black),
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
