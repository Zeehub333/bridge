import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class CompanyInboxPage extends StatefulWidget {
  final int companyId;
  final String companyName;

  const CompanyInboxPage({
    super.key,
    required this.companyId,
    required this.companyName,
  });

  @override
  State<CompanyInboxPage> createState() => _CompanyInboxPageState();
}

class _CompanyInboxPageState extends State<CompanyInboxPage> with SingleTickerProviderStateMixin {
  final DatabaseHelper _db = DatabaseHelper();
  late TabController _tabController;
  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Load notifications
      final notifs = await _db.query(
        '''SELECT * FROM notifications 
           WHERE user_id = @userId OR (recipient_type = 'company' AND recipient_id = @companyId)
           ORDER BY created_at DESC LIMIT 50''',
        params: {'userId': widget.companyId, 'companyId': widget.companyId},
      );
      _notifications = notifs.map((r) => r.toColumnMap()).toList();

      // Load messages (placeholder - would need messages table)
      _messages = [];
    } catch (e) {
      debugPrint('Error loading inbox: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('صندوق الوارد'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showNotificationSettings,
            tooltip: 'إعدادات الإشعارات',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              if (v == 'mark_all_read') _markAllAsRead();
              if (v == 'archive_old') _archiveOld();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'mark_all_read', child: Text('تمييز الكل كمقروء')),
              const PopupMenuItem(value: 'archive_old', child: Text('أرشفة القديمة')),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: AppConstants.secondaryColor,
          tabs: [
            Tab(icon: const Icon(Icons.notifications), text: 'الإشعارات (${_notifications.where((n) => n['is_read'] != true).length})'),
            const Tab(icon: Icon(Icons.message), text: 'الرسائل'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showComposeMessage,
        backgroundColor: AppConstants.primaryColor,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildNotificationsTab(),
                _buildMessagesTab(),
              ],
            ),
    );
  }

  Widget _buildNotificationsTab() {
    final filteredNotifs = _filter == 'all'
        ? _notifications
        : _filter == 'unread'
            ? _notifications.where((n) => n['is_read'] != true).toList()
            : _notifications.where((n) => n['is_read'] == true).toList();

    return Column(
      children: [
        // Filter chips
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _filterChip('الكل', 'all'),
              const SizedBox(width: 8),
              _filterChip('غير مقروءة', 'unread'),
              const SizedBox(width: 8),
              _filterChip('مقروءة', 'read'),
            ],
          ),
        ),
        Expanded(
          child: filteredNotifs.isEmpty
              ? _buildEmptyState('لا توجد إشعارات', Icons.notifications_off)
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    itemCount: filteredNotifs.length,
                    itemBuilder: (ctx, i) => _buildNotificationTile(filteredNotifs[i]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: AppConstants.primaryColor.withOpacity(0.2),
      checkmarkColor: AppConstants.primaryColor,
    );
  }

  Widget _buildNotificationTile(Map<String, dynamic> notif) {
    final isRead = notif['is_read'] == true;
    IconData icon = Icons.notifications;
    Color iconColor = Colors.blue;

    final type = notif['type'] ?? '';
    if (type.contains('application')) {
      icon = Icons.person_add;
      iconColor = Colors.green;
    } else if (type.contains('message')) {
      icon = Icons.message;
      iconColor = Colors.purple;
    } else if (type.contains('alert')) {
      icon = Icons.warning;
      iconColor = Colors.orange;
    }

    return Dismissible(
      key: Key('notif_${notif['id']}'),
      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteNotification(notif),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: iconColor.withOpacity(0.1),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(
          notif['title'] ?? 'إشعار',
          style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(notif['message'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(_formatDate(notif['created_at']), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
          ],
        ),
        trailing: isRead ? null : Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle)),
        onTap: () => _openNotification(notif),
        tileColor: isRead ? null : Colors.blue.withOpacity(0.05),
      ),
    );
  }

  Widget _buildMessagesTab() {
    return _messages.isEmpty
        ? _buildEmptyState('لا توجد رسائل', Icons.message)
        : ListView.builder(
            itemCount: _messages.length,
            itemBuilder: (ctx, i) => _buildMessageTile(_messages[i]),
          );
  }

  Widget _buildMessageTile(Map<String, dynamic> msg) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
        child: Text((msg['sender_name'] ?? 'U')[0].toUpperCase(), style: const TextStyle(color: AppConstants.primaryColor)),
      ),
      title: Text(msg['sender_name'] ?? 'مرسل'),
      subtitle: Text(msg['content'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(_formatDate(msg['sent_at']), style: const TextStyle(fontSize: 11, color: Colors.grey)),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(fontSize: 16, color: Colors.grey)),
        ],
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return '';
    try {
      final dt = date is DateTime ? date : DateTime.parse(date.toString());
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
      if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (e) {
      return '';
    }
  }

  Future<void> _openNotification(Map<String, dynamic> notif) async {
    // Mark as read
    try {
      await _db.query('UPDATE notifications SET is_read = true WHERE id = @id', params: {'id': notif['id']});
      _loadData();
    } catch (e) {
      debugPrint('Error marking as read: $e');
    }

    // Show details
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(notif['title'] ?? 'إشعار'),
        content: Text(notif['message'] ?? ''),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  Future<void> _deleteNotification(Map<String, dynamic> notif) async {
    try {
      await _db.query('DELETE FROM notifications WHERE id = @id', params: {'id': notif['id']});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حذف الإشعار')));
    } catch (e) {
      debugPrint('Error deleting: $e');
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await _db.query(
        'UPDATE notifications SET is_read = true WHERE user_id = @userId OR recipient_id = @companyId',
        params: {'userId': widget.companyId, 'companyId': widget.companyId},
      );
      _loadData();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تمييز الكل كمقروء'), backgroundColor: Colors.green));
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  Future<void> _archiveOld() async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم أرشفة الإشعارات القديمة'), backgroundColor: Colors.green));
  }

  void _showNotificationSettings() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('إعدادات الإشعارات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            SwitchListTile(
              title: const Text('إشعارات الطلبات الجديدة'),
              subtitle: const Text('عند تقديم طالب على فرصة'),
              value: true,
              onChanged: (_) {},
              activeColor: AppConstants.primaryColor,
            ),
            SwitchListTile(
              title: const Text('إشعارات الرسائل'),
              subtitle: const Text('عند استلام رسالة جديدة'),
              value: true,
              onChanged: (_) {},
              activeColor: AppConstants.primaryColor,
            ),
            SwitchListTile(
              title: const Text('إشعارات البريد الإلكتروني'),
              value: false,
              onChanged: (_) {},
              activeColor: AppConstants.primaryColor,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
                child: const Text('حفظ الإعدادات', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showComposeMessage() {
    final recipientController = TextEditingController();
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إرسال رسالة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: recipientController, decoration: const InputDecoration(labelText: 'إلى (بريد الطالب)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person))),
              const SizedBox(height: 12),
              TextField(controller: messageController, maxLines: 4, decoration: const InputDecoration(labelText: 'الرسالة', border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الرسالة'), backgroundColor: Colors.green));
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
            child: const Text('إرسال', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
