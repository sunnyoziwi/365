import 'package:flutter/material.dart';
import 'package:frontend/features/tour/data/datasources/tour_remote_datasource.dart';
import 'package:frontend/features/tour/data/models/tour_model.dart';
import 'package:frontend/features/tour/presentation/widgets/tour_card.dart';

// =====================================================
// TOUR PAGE — danh sách tour của 365 Care Travel
// =====================================================

class TourPage extends StatefulWidget {
  const TourPage({super.key});

  @override
  State<TourPage> createState() => _TourPageState();
}

class _TourPageState extends State<TourPage> {
  List<TourModel> _tours = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tours = await TourService.fetchTours();
    if (mounted) {
      setState(() {
        _tours = tours;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tours',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111111),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Curated journeys by 365 Care Travel',
                    style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _tours.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 64,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No tours available',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 360,
                            mainAxisSpacing: 20,
                            crossAxisSpacing: 20,
                            childAspectRatio: 0.84,
                          ),
                      itemCount: _tours.length,
                      itemBuilder: (_, i) => TourCard(
                        key: ValueKey(_tours[i].tourId),
                        tour: _tours[i],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

