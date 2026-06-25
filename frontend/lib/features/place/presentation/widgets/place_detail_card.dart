import 'package:flutter/material.dart';
import 'package:frontend/features/place/data/models/place_model.dart';
class PlaceDetailPanel extends StatefulWidget {
  final PlaceModel place; // Đổi từ Map sang PlaceModel
  final VoidCallback onClose;

  const PlaceDetailPanel({
    super.key,
    required this.place,
    required this.onClose,
  });

  @override
  State<PlaceDetailPanel> createState() => _PlaceDetailPanelState();
}

class _PlaceDetailPanelState extends State<PlaceDetailPanel> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final place = widget.place;

    // Format số lượng review (VD: 136000 -> 136.0k)
    final String reviewCountStr = place.reviewCount >= 1000 
        ? '${(place.reviewCount / 1000).toStringAsFixed(1)}k' 
        : place.reviewCount.toString();

    return Container(
      width: 800, // Độ rộng cố định cho panel trên Web/Desktop
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 30, offset: const Offset(-5, 0))
        ],
      ),
      child: Column(
        children: [
          // 1. TOP HEADER BAR
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
            child: Row(
              children: [
                IconButton(icon: const Icon(Icons.close), onPressed: widget.onClose),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.arrow_back), onPressed: () {}),
                const Spacer(),
                _buildOutlinedButton(Icons.favorite_border, "Save"),
                const SizedBox(width: 8),
                _buildOutlinedButton(Icons.check, "Added", isPrimary: true),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.map_outlined), onPressed: () {}),
                IconButton(icon: const Icon(Icons.headset_mic_outlined), onPressed: () {}),
                IconButton(icon: const Icon(Icons.ios_share), onPressed: () {}),
              ],
            ),
          ),

          // 2. SCROLLABLE CONTENT
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tên & Meta data
                        Text(place.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.star, size: 16),
                            const SizedBox(width: 4),
                            // Hiển thị Rating, Reviews, và City
                            Expanded(
                              child: Text(
                                "${place.rating} · $reviewCountStr reviews · ${place.city}", 
                                style: TextStyle(color: Colors.grey[700], fontSize: 15),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.waves, size: 16, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Text(place.category, style: TextStyle(color: Colors.grey[500], fontSize: 15)),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Lưới ảnh động lấy từ mảng photoUrls
                        _buildDynamicImageGallery(place.photoUrls),
                        const SizedBox(height: 16),

                        // Social Proof Mentions
                        Row(
                          children: [
                            const Icon(Icons.favorite, color: Colors.red, size: 16),
                            const SizedBox(width: 4),
                            Text("${place.mentionCount}", style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 16),
                            CircleAvatar(radius: 12, backgroundColor: Colors.purple.shade200, child: const Text("A", style: TextStyle(color: Colors.white, fontSize: 10))),
                            Transform.translate(offset: const Offset(-8, 0), child: const CircleAvatar(radius: 12, backgroundColor: Colors.grey, child: Icon(Icons.person, size: 12, color: Colors.white))),
                            const SizedBox(width: 4),
                            Text("Mentioned by ${place.mentionCount} people", style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Tabs
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SliverAppBarDelegate(
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      labelColor: Colors.black,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.black,
                      labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      tabs: const [
                        Tab(text: "Overview"),
                        Tab(text: "Guides"),
                        Tab(text: "Activities"),
                        Tab(text: "Reviews"),
                        Tab(text: "Location"),
                      ],
                    ),
                  ),
                ),

                // Nội dung Tab Overview
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Description
                        Text(
                          place.description,
                          style: const TextStyle(fontSize: 15, height: 1.6),
                        ),
                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 24),

                        // Info Grid (Address, Website, etc)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildInfoItem(Icons.location_on_outlined, "Address", "${place.address}\n\nGet directions ↗")),
                            Expanded(
                              child: Column(
                                children: [
                                  _buildInfoItem(Icons.open_in_new, "Website", place.website),
                                  const SizedBox(height: 24),
                                  _buildInfoItem(Icons.phone_outlined, "Phone", place.phone),
                                ],
                              ),
                            ),
                            // Nếu chuỗi hours có chữ "Đã đóng cửa", bạn có thể xử lý highlight màu đỏ
                            Expanded(child: _buildInfoItem(Icons.access_time, "Hours of operation", place.hours, highlightTitle: place.hours.contains("Đã đóng") ? "Closed now" : null)),
                          ],
                        ),
                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 24),

                        // FAQ / You might want to ask
                        const Text("You might want to ask", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        _buildFaqRow("What is the best time of year or day to visit ${place.name} for an enjoyable experience?"),
                        _buildFaqRow("What are some popular activities and events held in ${place.name} throughout the year?"),
                        _buildFaqRow("What dining or food options are available in or around ${place.name}?"),
                      ],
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

  // --- CÁC WIDGET HELPER ---

  Widget _buildOutlinedButton(IconData icon, String label, {bool isPrimary = false}) {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: Icon(icon, size: 18, color: isPrimary ? Colors.blue : Colors.black87),
      label: Text(label, style: TextStyle(color: isPrimary ? Colors.blue : Colors.black87, fontWeight: FontWeight.bold)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(color: isPrimary ? Colors.blue : Colors.grey.shade300),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  // Xử lý hiển thị lưới ảnh linh hoạt dựa trên số lượng ảnh thực tế
  Widget _buildDynamicImageGallery(List<String> photos) {
    if (photos.isEmpty) {
      return Container(
        height: 350,
        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(16)),
        child: const Center(child: Icon(Icons.image_not_supported, size: 48, color: Colors.grey)),
      );
    }

    if (photos.length == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(photos[0], fit: BoxFit.cover, height: 350, width: double.infinity),
      );
    }

    if (photos.length < 5) {
      return SizedBox(
        height: 350,
        child: Row(
          children: photos.map((url) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 4.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(url, fit: BoxFit.cover, height: double.infinity),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }

    // Đủ 5 ảnh trở lên -> Form 1 To 4 Nhỏ
    return SizedBox(
      height: 350,
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
              child: Image.network(photos[0], fit: BoxFit.cover, height: double.infinity),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 1,
            child: Column(
              children: [
                Expanded(child: Image.network(photos[1], fit: BoxFit.cover, width: double.infinity)),
                const SizedBox(height: 4),
                Expanded(child: Image.network(photos[2], fit: BoxFit.cover, width: double.infinity)),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 1,
            child: Column(
              children: [
                Expanded(child: ClipRRect(
                  borderRadius: const BorderRadius.only(topRight: Radius.circular(16)),
                  child: Image.network(photos[3], fit: BoxFit.cover, width: double.infinity),
                )),
                const SizedBox(height: 4),
                Expanded(child: ClipRRect(
                  borderRadius: const BorderRadius.only(bottomRight: Radius.circular(16)),
                  child: Image.network(photos[4], fit: BoxFit.cover, width: double.infinity),
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String title, String content, {String? highlightTitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.black87),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 4),
              if (highlightTitle != null) 
                Text(highlightTitle, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 14)),
              Text(content, style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildFaqRow(String question) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(question, style: const TextStyle(fontSize: 16))),
          const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.black54),
        ],
      ),
    );
  }
}

// Helper để TabBar có thể dính (sticky) khi scroll qua
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}