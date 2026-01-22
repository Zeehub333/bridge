import 'package:flutter/material.dart';
import '../../utils/constants.dart';
import '../../services/database_helper.dart';

class CollegeNotificationsPage extends StatefulWidget {
  final int collegeId;

  const CollegeNotificationsPage({super.key, required this.collegeId});

  @override
  State<CollegeNotificationsPage> createState() => _CollegeNotificationsPageState();
}

class _CollegeNotificationsPageState extends State<CollegeNotificationsPage> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final conn = await DatabaseHelper.getConnection();
      final result = await conn.execute('''
        SELECT * FROM notifications 
        WHERE sender_id = ${widget.collegeId} OR (recipient_type = 'college' AND recipient_id = ${widget.collegeId})
        ORDER BY created_at DESC
      ''');
      _notifications = result.map((row) => row.toColumnMap()).toList();
      await conn.close();
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التنبيهات'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showSendDialog,
        backgroundColor: AppConstants.primaryColor,
        child: const Icon(Icons.send),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : _buildNotificationsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('لا توجد تنبيهات', style: TextStyle(fontSize: 18, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildNotificationsList() {
    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notif = _notifications[index];
          final isSent = notif['sender_id'] == widget.collegeId;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isSent ? AppConstants.primaryColor : Colors.blue,
                child: Icon(isSent ? Icons.send : Icons.notifications, color: Colors.white),
              ),
              title: Text(notif['title'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notif['message'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    isSent ? 'مُرسَل' : 'مُستلَم',
                    style: TextStyle(fontSize: 12, color: isSent ? Colors.green : Colors.blue),
                  ),
                ],
              ),
              trailing: isSent ? IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteNotification(notif['id']),
              ) : null,
            ),
          );
        },
      ),
    );
  }

  void _showSendDialog() {
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    String recipientType = 'all_students';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إرسال تنبيه'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: recipientType,
                decoration: const InputDecoration(labelText: 'إرسال إلى'),
                items: const [
                  DropdownMenuItem(value: 'all_students', child: Text('جميع الطلاب')),
                  DropdownMenuItem(value: 'all_companies', child: Text('جميع الشركات')),
                ],
                onChanged: (v) => recipientType = v ?? 'all_students',
              ),
              const SizedBox(height: 16),
              TextField(controller: titleController, decoration: const InputDecoration(labelText: 'العنوان')),
              const SizedBox(height: 16),
              TextField(controller: messageController, maxLines: 3, decoration: const InputDecoration(labelText: 'الرسالة')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              _sendNotification(recipientType, titleController.text, messageController.text);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
            child: const Text('إرسال', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _sendNotification(String recipientType, String title, String message) async {
    if (title.isEmpty || message.isEmpty) return;
    try {
      final conn = await DatabaseHelper.getConnection();
      await conn.execute('''
        INSERT INTO notifications (sender_id, sender_role, recipient_type, title, message)
        VALUES (${widget.collegeId}, 'college', \$1, \$2, \$3)
      ''', parameters: [recipientType, title, message]);
      await conn.close();
      _loadNotifications();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال التنبيه'), backgroundColor: Colors.green));
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  Future<void> _deleteNotification(int id) async {
    try {
      final conn = await DatabaseHelper.getConnection();
      await conn.execute('DELETE FROM notifications WHERE id = $id AND sender_id = ${widget.collegeId}');
      await conn.close();
      _loadNotifications();
    } catch (e) {
      debugPrint('Error: $e');
    }
  }
}
