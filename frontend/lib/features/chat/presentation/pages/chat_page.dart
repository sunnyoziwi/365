import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:frontend/features/chat/data/models/chat_model.dart';
import 'package:frontend/features/map/domain/entities/map_item.dart';
import 'package:frontend/features/map/presentation/pages/map.dart';
import 'package:frontend/features/place/data/models/place_model.dart';
import 'package:frontend/features/place/presentation/widgets/place_detail_card.dart';
import 'package:frontend/features/chat/data/datasources/chat_service.dart';
import 'package:frontend/features/conversation/data/datasources/conversation_remote_datasource.dart';
import 'package:http/http.dart' as http;
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/chat/presentation/widgets/grid_message.dart';
import 'package:frontend/features/chat/presentation/widgets/row_message.dart';

// =====================================================
// CHAT PAGE
// =====================================================

class ChatPage extends StatefulWidget {
  final String? conversationId;
  final String? initialTripId;
  final void Function(String)? onConversationUpdated;
  final void Function(String tripId)? onTripLinked;

  /// Gọi khi load history từ DB và phát hiện conversation đã có trip_id
  /// → main.dart cập nhật _activeTripId để giữ qua tab switch
  final void Function(String tripId)? onTripRestored;

  const ChatPage({
    super.key,
    this.conversationId,
    this.initialTripId,
    this.onConversationUpdated,
    this.onTripLinked,
    this.onTripRestored,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  bool isMapExpanded = false;

  final ChatService _chatService = ChatService();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [];

  // Conversation
  String? _conversationId;

  // Trip dropdown
  List<Map<String, String>> _trips = [];
  String? _selectedTripId;

  // Map state
  List<PlaceModel> _allPlacesOnMap = [];
  String? _selectedPlaceIdOnMap;

  // Highlight
  String? _highlightedMessageId;

  // Detail panel state
  bool _isPanelOpen = false;
  PlaceModel? _selectedPlace;

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    // Khôi phục trip đã gắn từ main.dart (giữ qua tab switch)
    if (widget.initialTripId != null) {
      _selectedTripId = widget.initialTripId;
    }
    _loadTrips();
    _scrollController.addListener(() {
      if (_scrollController.offset <= 50 && _hasMoreMessages) {
        _loadMoreMessages();
      }
    });
    _inputFocusNode.addListener(() {
      setState(() {}); // rebuild để đổi màu viền khi focus
    });
    if (widget.conversationId != null) {
      _loadConversationHistory(widget.conversationId!);
    } else {
      _messages.add(
        ChatMessage(
          isUser: false,
          text:
              "Xin chào! 👋 Mình là trợ lý AI của 365 Travel. Mình có thể giúp gì cho chuyến đi của bạn?",
        ),
      );
    }
  }

  @override
  void dispose() {
    _inputFocusNode.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _loadingHistory = false;
  bool _hasMoreMessages = false;
  int _messageSkip = 0;
  static const int _pageSize = 20;

  Future<void> _loadConversationHistory(String conversationId) async {
    if (_loadingHistory) return;
    setState(() => _loadingHistory = true);

    try {
      final r = await http.get(
        Uri.parse(
          'http://localhost:8000/api/conversations/$conversationId'
          '?limit=$_pageSize&skip=$_messageSkip',
        ),
      );

      if (r.statusCode != 200) {
        _addWelcomeMessage();
        return;
      }

      final data = jsonDecode(r.body);
      final messages = data['messages'] as List? ?? [];
      final total = data['total'] as int? ?? 0;
      _hasMoreMessages = data['has_more'] as bool? ?? false;
      _messageSkip = total - messages.length;

      // Khôi phục trip đã gắn vào conversation này từ DB
      final savedTripId = data['trip_id'] as String?;
      if (savedTripId != null && savedTripId.isNotEmpty) {
        setState(() => _selectedTripId = savedTripId);
        // Báo lên main.dart để giữ _activeTripId qua tab switch
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.onTripRestored?.call(savedTripId);
        });
      }

      if (messages.isEmpty) {
        _addWelcomeMessage();
        return;
      }

      final List<ChatMessage> loaded = [];
      for (final msg in messages) {
        final role = msg['role'] as String? ?? 'user';
        final content = msg['content'] as String? ?? '';
        if (content.isEmpty) continue;

        final chatMsg = ChatMessage(
          isUser: role == 'user',
          text: content,
          format: (msg['format'] as String?) == 'ROW'
              ? ChatFormat.row
              : ChatFormat.grid,
        );

        final placesRaw = msg['places'] as List?;
        if (placesRaw != null) {
          chatMsg.places = placesRaw
              .map((p) => PlaceModel.fromJson(p as Map<String, dynamic>))
              .toList();
          for (final place in chatMsg.places) {
            if (!_allPlacesOnMap.any((p) => p.placeId == place.placeId)) {
              _allPlacesOnMap.add(place);
            }
          }
        }
        loaded.add(chatMsg);
      }

      if (mounted) {
        setState(() => _messages.addAll(loaded));
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (e) {
      debugPrint('Load history error: $e');
      _addWelcomeMessage();
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _loadMoreMessages() async {
    if (_loadingHistory || !_hasMoreMessages || _conversationId == null) return;
    _messageSkip = (_messageSkip - _pageSize).clamp(0, 99999);
    await _loadConversationHistory(_conversationId!);
  }

  void _addWelcomeMessage() {
    if (mounted) {
      setState(
        () => _messages.add(
          ChatMessage(
            isUser: false,
            text:
                "Xin chào! 👋 Mình là trợ lý AI của 365 Travel. Mình có thể giúp gì cho chuyến đi của bạn?",
          ),
        ),
      );
    }
  }

  Future<void> _loadTrips() async {
    try {
      final r = await http.get(Uri.parse('http://localhost:8000/api/trips'));
      if (r.statusCode == 200) {
        final list = jsonDecode(r.body) as List;
        final trips = list
            .map(
              (j) => {
                'trip_id': j['trip_id']?.toString() ?? '',
                'title': j['title']?.toString() ?? 'New Trip',
              },
            )
            .toList();
        setState(() {
          _trips = trips;
          // Nếu _selectedTripId đã được set từ DB nhưng trips chưa load
          // thì giờ trips đã có → validValue trong dropdown sẽ hiện đúng
          // Không cần làm gì thêm, setState này tự trigger rebuild
        });
      }
    } catch (_) {}
  }

  /// User chọn trip ở dropdown → gắn (move) conversation hiện tại vào trip
  /// ngay lập tức, không cần đợi gửi message.
  Future<void> _onTripSelected(String? tripId) async {
    setState(() => _selectedTripId = tripId);

    if (tripId == null || _conversationId == null) return;

    await ConversationService.linkToTrip(_conversationId!, tripId);

    final tripTitle =
        _trips.firstWhere(
          (t) => t['trip_id'] == tripId,
          orElse: () => {'title': 'the trip'},
        )['title'] ??
        'the trip';

    if (mounted) _showToast('Chat moved to $tripTitle');

    widget.onTripLinked?.call(tripId);
  }

  void _showToast(String message) {
    OverlayEntry? entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        right: 24,
        bottom: 24,
        child: Material(
          color: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(entry);
    Future.delayed(const Duration(seconds: 3), () {
      entry?.remove();
      entry = null;
    });
  }

  // ==========================================
  // MAP LOGIC
  // ==========================================

  Future<void> _addPlaceToMap(PlaceModel place) async {
    if (_allPlacesOnMap.any((p) => p.placeId == place.placeId)) return;
    if (mounted) {
      setState(() {
        _allPlacesOnMap.add(place);
        if (_messages.isNotEmpty) {
          _messages.last.places = List.from(_messages.last.places)..add(place);
        }
      });
    }
  }

  // ==========================================
  // SEND QUERY
  // ==========================================

  void _sendQuery() {
    final query = _inputController.text.trim();
    if (query.isEmpty) return;

    _inputController.clear();

    setState(() {
      _messages.add(ChatMessage(isUser: true, text: query));
      _messages.add(
        ChatMessage(
          isUser: false,
          text: '',
          places: [],
          format: ChatFormat.grid,
          isLoading: true,
        ),
      );
    });

    _scrollToIndex(_messages.length - 2);

    _chatService
        .sendMessage(
          query,
          conversationId: _conversationId,
          tripId: _selectedTripId,
        )
        .listen(
          (chunk) async {
            if (chunk.type == "format") {
              setState(() {
                if (_messages.isNotEmpty) {
                  _messages.last.format = chunk.data as ChatFormat;
                  _messages.last.isLoading = false;
                }
              });
            } else if (chunk.type == "text") {
              setState(() {
                if (_messages.isNotEmpty) {
                  _messages.last.text += chunk.data as String;
                  _messages.last.isLoading = false;
                }
              });
              _scrollToBottom();
            } else if (chunk.type == "place") {
              try {
                final place = PlaceModel.fromJson(
                  chunk.data as Map<String, dynamic>,
                );
                await _addPlaceToMap(place);
              } catch (e) {
                debugPrint("❌ Lỗi parse place: $e");
              }
            } else if (chunk.type == "meta") {
              final meta = chunk.data as Map<String, dynamic>;
              if (meta['conversation_id'] != null) {
                final cid = meta['conversation_id'] as String;
                setState(() => _conversationId = cid);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) widget.onConversationUpdated?.call(cid);
                });
              }
            } else if (chunk.type == "error") {
              setState(() {
                if (_messages.isNotEmpty) {
                  _messages.last.text = "Lỗi: ${chunk.data}";
                  _messages.last.isLoading = false;
                }
              });
            }
          },
          onError: (error) {
            setState(() {
              if (_messages.isNotEmpty) {
                _messages.last.text = "Lỗi kết nối. Vui lòng thử lại.";
                _messages.last.isLoading = false;
              }
            });
          },
        );
  }

  void _scrollToIndex(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final approxOffset = (index * 120.0).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.animateTo(
        approxOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    });
  }

  void _navigateToPlace(PlaceModel place) {
    setState(() {
      _selectedPlaceIdOnMap = place.placeId;
    });
  }

  void _toggleHighlight(ChatMessage msg) {
    if (_highlightedMessageId == msg.id) {
      setState(() {
        _highlightedMessageId = null;
        _selectedPlaceIdOnMap = null;
      });
    } else {
      setState(() {
        _highlightedMessageId = msg.id;
        if (msg.places.isNotEmpty) {
          _selectedPlaceIdOnMap = msg.places.first.placeId;
        }
      });
    }
  }

  void _clearHighlight() {
    setState(() {
      _highlightedMessageId = null;
      _selectedPlaceIdOnMap = null;
    });
  }

  List<MapItem> get _mapItems => _allPlacesOnMap
      .map(
        (place) => MapItem(
          id: place.placeId,
          lat: place.lat,
          lng: place.lng,
          title: place.name,
          priceTag: place.price,
          categoryIcon: place.category,
          rawData: place,
        ),
      )
      .toList();

  Widget _buildHighlightBanner() {
    final msg = _messages.firstWhere(
      (m) => m.id == _highlightedMessageId,
      orElse: () => ChatMessage(isUser: false),
    );
    final count = msg.places.length;

    return Positioned(
      top: 16,
      left: 60,
      right: 16,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.place, size: 14, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                '$count địa điểm đang highlight',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _clearHighlight,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPanel(PlaceModel place) {
    setState(() {
      _selectedPlace = place;
      _isPanelOpen = true;
    });
  }

  void _closePanel() => setState(() {
    _isPanelOpen = false;
    _selectedPlace = null;
  });

  // ==========================================
  // MESSAGE UI
  // ==========================================

  Widget _buildMessageUI(ChatMessage msg) {
    if (msg.isLoading) return const _DotLoadingIndicator();

    final bool isHighlighted = _highlightedMessageId == msg.id;
    final Widget content;

    if (msg.format == ChatFormat.row) {
      content = RowMessage(
        text: msg.text,
        places: msg.places,
        onTapPlace: _openPanel,
        onHoverPlace: _navigateToPlace,
      );
    } else {
      content = GridMessage(
        text: msg.text,
        places: msg.places,
        onTapPlace: _openPanel,
      );
    }

    if (msg.places.isEmpty) return content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        content,
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => _toggleHighlight(msg),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isHighlighted ? Colors.black87 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isHighlighted ? Colors.black87 : Colors.grey.shade300,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.map_outlined,
                  size: 14,
                  color: isHighlighted ? Colors.white : Colors.grey.shade600,
                ),
                const SizedBox(width: 5),
                Text(
                  isHighlighted
                      ? 'Đang hiện ${msg.places.length} trên bản đồ'
                      : 'Xem ${msg.places.length} địa điểm trên bản đồ',
                  style: TextStyle(
                    fontSize: 12,
                    color: isHighlighted ? Colors.white : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final bool hasText = _inputController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final double totalWidth = constraints.maxWidth;
              final double mapWidth = isMapExpanded
                  ? totalWidth
                  : totalWidth * 0.35;

              return Stack(
                children: [
                  // CHAT COLUMN
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: isMapExpanded ? 0 : totalWidth * 0.65,
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                '365 Travel Agent',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              if (_trips.isNotEmpty)
                                _TripDropdown(
                                  trips: _trips,
                                  selectedTripId: _selectedTripId,
                                  onChanged: _onTripSelected,
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          Expanded(
                            child: ListView.builder(
                              controller: _scrollController,
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final msg = _messages[index];

                                if (msg.isUser) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (index > 0)
                                        Divider(
                                          color: Colors.grey.shade200,
                                          thickness: 1,
                                          height: 40,
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 16,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 32,
                                              height: 32,
                                              margin: const EdgeInsets.only(
                                                right: 12,
                                                top: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.blue.shade400,
                                                image: const DecorationImage(
                                                  image: NetworkImage(
                                                    'https://ui-avatars.com/api/?name=User&background=0D8ABC&color=fff&size=64',
                                                  ),
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 5,
                                                ),
                                                child: Text(
                                                  msg.text,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: 32,
                                    right: 20,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: const BoxDecoration(
                                          color: Colors.black,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.auto_awesome,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(child: _buildMessageUI(msg)),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),

                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(top: 16),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: _inputFocusNode.hasFocus
                                    ? AppTheme.primary
                                    : Colors.grey.shade300,
                                width: _inputFocusNode.hasFocus ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.add,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {},
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _inputController,
                                    focusNode: _inputFocusNode,
                                    onChanged: (_) => setState(() {}),
                                    onSubmitted: (_) => _sendQuery(),
                                    decoration: const InputDecoration(
                                      hintText: "Ask anything",
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.arrow_upward,
                                      color: Colors.white,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor: hasText
                                          ? AppTheme.primary
                                          : AppTheme.accent.withOpacity(0.5),
                                    ),
                                    onPressed: hasText ? _sendQuery : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // MAP COLUMN
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOutCubic,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: mapWidth,
                    child: Stack(
                      children: [
                        MapWidget(
                          items: _mapItems,
                          selectedItemId: _selectedPlaceIdOnMap,
                          onClickItem: (item) {
                            setState(() {
                              _selectedPlaceIdOnMap = item.id;
                            });
                            _openPanel(item.rawData);
                          },
                          onMapClick: () {
                            setState(() {
                              _selectedPlaceIdOnMap = null;
                            });
                          },
                        ),
                        Positioned(
                          top: 32,
                          left: 16,
                          child: FloatingActionButton(
                            mini: true,
                            backgroundColor: Colors.white,
                            onPressed: () =>
                                setState(() => isMapExpanded = !isMapExpanded),
                            child: Icon(
                              isMapExpanded
                                  ? Icons.arrow_forward_ios
                                  : Icons.arrow_back_ios_new,
                              color: Colors.black87,
                              size: 16,
                            ),
                          ),
                        ),
                        if (_highlightedMessageId != null)
                          _buildHighlightBanner(),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          if (_isPanelOpen)
            GestureDetector(
              onTap: _closePanel,
              child: Container(color: Colors.black.withOpacity(0.35)),
            ),

          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeInOutCubic,
            top: 0,
            bottom: 0,
            right: _isPanelOpen ? 0 : -850,
            child: _selectedPlace != null
                ? PlaceDetailPanel(place: _selectedPlace!, onClose: _closePanel)
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// LOADING DOTS
// =====================================================

class _DotLoadingIndicator extends StatefulWidget {
  const _DotLoadingIndicator();
  @override
  State<_DotLoadingIndicator> createState() => _DotLoadingIndicatorState();
}

class _DotLoadingIndicatorState extends State<_DotLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (i) {
          final t = ((_ctrl.value * 3) - i).clamp(0.0, 1.0);
          final scale = t < 0.5 ? 1.0 + t * 0.6 : 1.3 - (t - 0.5) * 0.6;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// =====================================================
// TRIP DROPDOWN
// =====================================================

class _TripDropdown extends StatelessWidget {
  final List<Map<String, String>> trips;
  final String? selectedTripId;
  final void Function(String?) onChanged;

  const _TripDropdown({
    required this.trips,
    required this.selectedTripId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Chỉ dùng selectedTripId nếu nó thực sự có trong list trips
    // Tránh lỗi khi trips chưa load xong hoặc trip đã bị xóa
    final validValue =
        selectedTripId != null &&
            trips.any((t) => t['trip_id'] == selectedTripId)
        ? selectedTripId
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: validValue,
          hint: const Row(
            children: [
              Icon(Icons.add, size: 14, color: Colors.grey),
              SizedBox(width: 4),
              Text(
                'Add to trip',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
          isDense: true,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            size: 16,
            color: Colors.grey,
          ),
          items: [
            const DropdownMenuItem<String>(
              value: null,
              child: Row(
                children: [
                  Icon(Icons.add, size: 14, color: Colors.grey),
                  SizedBox(width: 6),
                  Text('No trip', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
            ...trips.map(
              (t) => DropdownMenuItem<String>(
                value: t['trip_id'],
                child: Row(
                  children: [
                    const Icon(
                      Icons.map_outlined,
                      size: 14,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      t['title'] ?? '',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
