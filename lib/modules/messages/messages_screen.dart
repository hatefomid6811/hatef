import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import 'sports_group_create_screen.dart';
import '../../widgets/ad_placements.dart';
import '../../widgets/app_header.dart';
import '../../widgets/shell_router.dart';

// زمینه پیام‌رسان با واترمارک کم‌رنگ.
Widget buildChatBackground(BuildContext context, Widget child) {
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;

  return Container(
    decoration: BoxDecoration(
      color: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F6F8),
      image: DecorationImage(
        image: const AssetImage('assets/images/hatef_logo.webp'),
        repeat: ImageRepeat.repeat,
        colorFilter: ColorFilter.mode(
          Colors.white.withOpacity(isDarkMode ? 0.02 : 0.04),
          BlendMode.dstIn,
        ),
      ),
    ),
    child: child,
  );
}

enum ChatWallpaper {
  group('assets/images/chat_group.webp'),
  channel('assets/images/chat_channel.webp'),
  privateChat('assets/images/chat_private.webp'),
  unknown(null);

  const ChatWallpaper(this.asset);

  final String? asset;

  static ChatWallpaper fromThread(Map<dynamic, dynamic> thread) {
    for (final value in [thread['kind'], thread['thread_type'], thread['type']]) {
      if (value is! String) continue;
      switch (value.trim().toLowerCase()) {
        case 'group':
          return group;
        case 'channel':
          return channel;
        case 'private':
        case 'direct':
        case 'dm':
          return privateChat;
      }
    }
    if (thread['is_channel'] == true) return channel;
    if (thread['is_group'] == true) return group;
    if (thread['is_private'] == true || thread['is_direct'] == true) {
      return privateChat;
    }

    // The school announcements channel may not expose a kind in older data.
    final title = thread['title'] ?? thread['subject'];
    if (title is String &&
        title.trim().replaceAll('\u200c', ' ') == 'کانال اطلاعیه های مدرسه') {
      return channel;
    }
    return unknown;
  }

  BoxDecoration get decoration {
    final path = asset;
    return BoxDecoration(
      image: path == null
          ? null
          : DecorationImage(image: AssetImage(path), fit: BoxFit.cover),
    );
  }
}

/// میانبر ساخت گروه یا کانال ورزشی؛ در سربرگ صفحه پیام‌ها قرار می‌گیرد.
Widget buildSportsTeacherGroupActionCard(BuildContext context) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF0F172A),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2)),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          onPressed: () {
            ShellRouter.push(context, const SportsGroupCreateScreen());
          },
          icon: const Icon(Icons.group_add, color: Colors.white, size: 20),
          label: const Text('ساخت گروه/کانال ورزشی', style: TextStyle(color: Colors.white, fontSize: 13)),
        ),
        const Text('میز کار دبیر ورزش', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    ),
  );
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});


  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}


class _MessagesScreenState extends State<MessagesScreen> {
  bool _isLoading = true;
  List<dynamic> _threads = [];
  String? _errorMessage;


  @override
  void initState() {
    super.initState();
    _fetchThreads();
  }


  Future<void> _fetchThreads() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });


    try {
      final response = await ApiClient.get('/api/v1/threads/', auth: true);
      if (mounted) {
        setState(() {
          if (response is List) {
            _threads = response;
          } else if (response is Map && response.containsKey('results')) {
            _threads = response['results'];
          } else {
            _threads = [];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'خطا در بارگذاری گفتگوها: ${e.toString()}';
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context)
          ? AppBar(
              toolbarHeight: 44,
              backgroundColor: Colors.transparent,
              elevation: 0,
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _fetchThreads,
                ),
              ],
            ) as PreferredSizeWidget
          : SchoolHeader(title: 'صندوق گفتگوها و پیام‌ها'),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: AdPlacementRows([['S3', 'S4']]),
          ),
          Expanded(child: _buildThreads()),
        ],
      ),
    );
  }

  Widget _buildThreads() => _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _fetchThreads,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                )
              : _threads.isEmpty
                  ? const Center(
                      child: Text(
                        'هیچ گفتگویی یافت نشد.',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _threads.length,
                      itemBuilder: (context, index) {
                        final thread = _threads[index];
                        final threadId = thread['id'];
                        final title = thread['title'] ??
                            thread['subject'] ??
                            'گفتگوی بدون عنوان';
                        final updatedAt = thread['updated_at'] ?? '';
                        final unreadCount = thread['unread_count'] ?? 0;


                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          elevation: 1,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: unreadCount > 0
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey.shade300,
                              child: Icon(
                                Icons.chat_bubble_outline,
                                color: unreadCount > 0
                                    ? Colors.white
                                    : Colors.black54,
                              ),
                            ),
                            title: Text(
                              title,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              'آخرین به‌روزرسانی: $updatedAt',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: unreadCount > 0
                                ? Badge(
                                    label: Text(unreadCount.toString()),
                                    child: const Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                    ),
                                  )
                                : const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () {
                              if (threadId != null) {
                                ShellRouter.push(
                                  context,
                                  ChatDetailScreen(
                                    threadId: threadId,
                                    threadTitle: title,
                                    wallpaper: ChatWallpaper.fromThread(thread),
                                  ),
                                );
                                _fetchThreads();
                              }
                            },
                          ),
                        );
                      },
                    );
}


class ChatDetailScreen extends StatefulWidget {
  final dynamic threadId;
  final String threadTitle;
  final ChatWallpaper wallpaper;


  const ChatDetailScreen({
    super.key,
    required this.threadId,
    required this.threadTitle,
    this.wallpaper = ChatWallpaper.unknown,
  });


  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}


class _ChatDetailScreenState extends State<ChatDetailScreen> {
  bool _isLoading = true;
  List<dynamic> _messages = [];
  String? _errorMessage;
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;


  @override
  void initState() {
    super.initState();
    _fetchMessages();
    _markThreadAsRead();
  }


  Future<void> _fetchMessages() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });


    try {
      final response = await ApiClient.get(
        '/api/v1/messages/?thread=${widget.threadId}',
        auth: true,
      );
      if (mounted) {
        setState(() {
          if (response is List) {
            _messages = response;
          } else if (response is Map && response.containsKey('results')) {
            _messages = response['results'];
          } else {
            _messages = [];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'خطا در بارگذاری پیام‌ها: ${e.toString()}';
        });
      }
    }
  }


  Future<void> _markThreadAsRead() async {
    try {
      await ApiClient.post(
        '/api/v1/threads/${widget.threadId}/mark_read/',
        {},
        auth: true,
      );
    } catch (_) {
      // نادیده گرفتن خطای خوانده شدن در صورت عدم پشتیبانی بک‌اند در برخی نسخه‌ها
    }
  }


  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;


    setState(() {
      _isSending = true;
    });


    try {
      await ApiClient.post(
        '/api/v1/messages/',
        {
          'thread': widget.threadId,
          'body': text,
        },
        auth: true,
      );


      _messageController.clear();
      await _fetchMessages();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پیام: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }


  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Widget _buildMessageArea() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
      );
    }
    if (_messages.isEmpty) {
      return const Center(
        child: Text(
          'هنوز پیامی در این گفتگو ثبت نشده است.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[_messages.length - 1 - index];
        final body = msg['body'] ?? msg['content'] ?? '';
        final senderName =
            msg['sender_name'] ?? msg['sender']?.toString() ?? 'کاربر';
        final createdAt = msg['created_at'] ?? '';

        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  senderName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 4),
                Text(body),
                const SizedBox(height: 4),
                Text(
                  createdAt,
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context)
          ? AppBar(
              toolbarHeight: 44,
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded),
                tooltip: 'بازگشت',
                onPressed: () => ShellRouter.pop(),
              ),
              title: Text(
                widget.threadTitle,
                style: const TextStyle(fontSize: 15),
              ),
            ) as PreferredSizeWidget
          : SchoolHeader(title: widget.threadTitle),
      body: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: widget.wallpaper.decoration,
              child: _buildMessageArea(),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'پیام خود را بنویسید...',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send, color: Colors.blue),
                  onPressed: _isSending ? null : _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
