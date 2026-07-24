import 'package:frontend/core/data/models/conversation_model.dart';
import 'package:frontend/core/data/datasources/conversation_remote_datasource.dart';
import 'package:flutter/material.dart';
import 'package:frontend/core/config/theme/app_theme.dart';
import 'package:frontend/features/chat/presentation/pages/chat_page.dart';
import 'package:frontend/features/trip/presentation/pages/trip_page.dart';
import 'package:frontend/features/trip/presentation/pages/trip_detail_page.dart';
import 'package:frontend/features/saved/presentation/pages/saved_page.dart';
import 'package:frontend/features/tour/presentation/pages/tour_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '365 Travel',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.white,
        ),
        home: const MainLayout(),
      );
}

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});
  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;
  bool _isExpanded = true;

  List<ConversationItem> _conversations = [];
  String? _activeConversationId;

  String? _openTripId;
  String? _openTripTitle;
  int _tripChatsRefreshTick = 0;
  String? _activeTripId;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    final list = await ConversationService.fetchAll();
    if (list.isEmpty) {
      final newId = await ConversationService.create();
      if (newId != null && mounted) {
        final newConv = ConversationItem(conversationId: newId, title: 'New Chat');
        setState(() {
          _conversations = [newConv];
          _activeConversationId = newId;
        });
      }
    } else {
      setState(() {
        _conversations = list;
        _activeConversationId ??= list.first.conversationId;
      });
    }
  }

  void _onConversationUpdated(String conversationId) {
    _loadConversations();
    setState(() => _activeConversationId = conversationId);
  }

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
      if (index == 0) _isExpanded = true;
    });
  }

  void _onConversationTapped(String conversationId) {
    final conv = _conversations.where((c) => c.conversationId == conversationId).firstOrNull;
    setState(() {
      _activeConversationId = conversationId;
      _activeTripId = conv?.tripId;
      _selectedIndex = 0;
    });
  }

  void _openTrip(String tripId, String title) {
    setState(() { _openTripId = tripId; _openTripTitle = title; });
  }

  void _closeTripDetail() {
    setState(() { _openTripId = null; _openTripTitle = null; });
  }

  void _openChatFromTrip(String conversationId) {
    setState(() {
      _activeConversationId = conversationId;
      _openTripId = null;
      _openTripTitle = null;
      _selectedIndex = 0;
    });
  }

  void _onTripLinked(String tripId) {
    final idx = _conversations.indexWhere((c) => c.conversationId == _activeConversationId);
    if (idx != -1) _conversations[idx].tripId = tripId;
    setState(() { _activeTripId = tripId; _tripChatsRefreshTick++; });
  }

  Future<void> _renameConversation(ConversationItem conv) async {
    final ctrl = TextEditingController(text: conv.title);
    final res = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename chat'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, ctrl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (res != null && res.isNotEmpty) {
      await ConversationService.rename(conv.conversationId, res);
      setState(() => conv.title = res);
    }
  }

  Future<void> _deleteConversation(ConversationItem conv) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete chat?'),
        content: Text('Delete "${conv.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await ConversationService.delete(conv.conversationId);
      setState(() {
        _conversations.remove(conv);
        if (_activeConversationId == conv.conversationId) _activeConversationId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          _buildSidebar(),
          VerticalDivider(thickness: 1, width: 1, color: Colors.grey.shade200),
          Expanded(child: _buildCurrentTab()),
        ],
      ),
    );
  }

  Widget _buildCurrentTab() {
    switch (_selectedIndex) {
      case 0:
        return ChatPage(
          key: ValueKey(_activeConversationId ?? 'new'),
          conversationId: _activeConversationId,
          onConversationUpdated: _onConversationUpdated,
          onTripLinked: _onTripLinked,
          onTripRestored: (tripId) => setState(() => _activeTripId = tripId),
          initialTripId: _activeTripId,
        );
      case 1:
        if (_openTripId != null) {
          return TripDetailPage(
            key: ValueKey(_openTripId),
            tripId: _openTripId!,
            title: _openTripTitle ?? 'My Trip',
            onBack: _closeTripDetail,
            onOpenChat: _openChatFromTrip,
            refreshSignal: _tripChatsRefreshTick,
          );
        }
        return TripPage(
          key: const ValueKey('trip_page'),
          onOpenTrip: _openTrip,
        );
      case 2:
        return const SavedPage(key: ValueKey('saved_page'));
      case 3:
        return const TourPage(key: ValueKey('tour_page'));
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSidebar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      width: _isExpanded ? 240 : 80,
      color: Colors.grey.shade50,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      child: Column(
        crossAxisAlignment: _isExpanded ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Image.asset('assets/365logo.png', height: 32, width: 32, fit: BoxFit.contain),
              if (_isExpanded) ...[
                const SizedBox(width: 10),
                const Text('365 Travel',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold,
                        color: AppTheme.primary, letterSpacing: -0.3)),
              ],
            ]),
          ),
          const SizedBox(height: 28),

          // New Chat
          InkWell(
            onTap: () async {
              final newId = await ConversationService.create();
              if (newId != null && mounted) {
                final newConv = ConversationItem(conversationId: newId, title: 'New Chat');
                setState(() {
                  _conversations.insert(0, newConv);
                  _activeConversationId = newId;
                  _activeTripId = null;
                  _selectedIndex = 0;
                  _isExpanded = true;
                });
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: _isExpanded ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add, color: Colors.black54),
                  if (_isExpanded)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('New Chat',
                          style: TextStyle(fontWeight: FontWeight.w500, color: Colors.black54)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment:
                    _isExpanded ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                children: [
                  _SidebarItem(
                    icon: Icons.chat_bubble_outline, selectedIcon: Icons.chat_bubble,
                    label: 'Chat', isSelected: _selectedIndex == 0,
                    isExpanded: _isExpanded, onTap: () => _onTabSelected(0),
                  ),

                  if (_isExpanded && _selectedIndex == 0) ...[
                    const SizedBox(height: 4),
                    _buildConversationList(),
                    const SizedBox(height: 8),
                  ] else
                    const SizedBox(height: 16),

                  _SidebarItem(
                    icon: Icons.map_outlined, selectedIcon: Icons.map,
                    label: 'Trips', isSelected: _selectedIndex == 1,
                    isExpanded: _isExpanded, onTap: () => _onTabSelected(1),
                  ),
                  const SizedBox(height: 16),
                  _SidebarItem(
                    icon: Icons.bookmark_border, selectedIcon: Icons.bookmark,
                    label: 'Saved', isSelected: _selectedIndex == 2,
                    isExpanded: _isExpanded, onTap: () => _onTabSelected(2),
                  ),
                  const SizedBox(height: 16),
                  _SidebarItem(
                    icon: Icons.grid_view, selectedIcon: Icons.grid_view_rounded,
                    label: 'Tour', isSelected: _selectedIndex == 3,
                    isExpanded: _isExpanded, onTap: () => _onTabSelected(3),
                  ),
                ],
              ),
            ),
          ),

          _SidebarItem(
            icon: _isExpanded ? Icons.keyboard_double_arrow_left : Icons.keyboard_double_arrow_right,
            selectedIcon: _isExpanded ? Icons.keyboard_double_arrow_left : Icons.keyboard_double_arrow_right,
            label: 'Collapse', isSelected: false, isExpanded: _isExpanded,
            onTap: () => setState(() => _isExpanded = !_isExpanded),
          ),
          const SizedBox(height: 16),
          _SidebarItem(
            icon: Icons.settings_outlined, selectedIcon: Icons.settings,
            label: 'Settings', isSelected: false,
            isExpanded: _isExpanded, onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildConversationList() {
    if (_conversations.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(left: 28, bottom: 4),
        child: Text('No chats yet', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: 28, top: 4, bottom: 4),
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: Colors.grey.shade300, width: 2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _conversations.take(8).map((conv) {
            final isActive = _activeConversationId == conv.conversationId;
            return _ConversationSubItem(
              label: conv.title,
              isActive: isActive,
              onTap: () => _onConversationTapped(conv.conversationId),
              onRename: () => _renameConversation(conv),
              onDelete: () => _deleteConversation(conv),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// CONVERSATION SUB ITEM
// ─────────────────────────────────────────────────────

class _ConversationSubItem extends StatefulWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap, onRename, onDelete;

  const _ConversationSubItem({
    required this.label, required this.isActive,
    required this.onTap, required this.onRename, required this.onDelete,
  });

  @override
  State<_ConversationSubItem> createState() => _ConversationSubItemState();
}

class _ConversationSubItemState extends State<_ConversationSubItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(left: 10, bottom: 2),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
          decoration: BoxDecoration(
            color: widget.isActive ? Colors.grey.shade200
                : (_hovered ? Colors.grey.shade100 : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Expanded(
              child: Text(widget.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w500,
                    color: widget.isActive ? Colors.black87 : Colors.grey.shade600,
                  ),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (_hovered || widget.isActive)
              SizedBox(
                width: 24, height: 24,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 16,
                  icon: Icon(Icons.more_horiz, size: 16, color: Colors.grey.shade500),
                  onSelected: (v) {
                    if (v == 'rename') widget.onRename();
                    if (v == 'delete') widget.onDelete();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'rename', child: Row(children: [
                      Icon(Icons.edit_outlined, size: 15), SizedBox(width: 8),
                      Text('Rename', style: TextStyle(fontSize: 13)),
                    ])),
                    const PopupMenuItem(value: 'delete', child: Row(children: [
                      Icon(Icons.delete_outline, size: 15, color: Colors.red), SizedBox(width: 8),
                      Text('Delete', style: TextStyle(fontSize: 13, color: Colors.red)),
                    ])),
                  ],
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// SIDEBAR ITEM
// ─────────────────────────────────────────────────────

class _SidebarItem extends StatefulWidget {
  final IconData icon, selectedIcon;
  final String label;
  final bool isSelected, isExpanded;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon, required this.selectedIcon, required this.label,
    required this.isSelected, required this.isExpanded, required this.onTap,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: widget.isSelected ? AppTheme.primary.withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: widget.isExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: _hovered || widget.isSelected ? 1.2 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: Icon(
                _hovered || widget.isSelected ? widget.selectedIcon : widget.icon,
                color: widget.isSelected ? AppTheme.primary
                    : (_hovered ? Colors.black87 : Colors.grey.shade600),
                size: 24,
              ),
            ),
            if (widget.isExpanded)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Text(widget.label,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: widget.isSelected ? AppTheme.primary
                              : (_hovered ? Colors.black87 : Colors.grey.shade700)),
                      maxLines: 1, overflow: TextOverflow.clip),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}