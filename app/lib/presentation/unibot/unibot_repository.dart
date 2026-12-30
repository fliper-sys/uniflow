import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/language.dart';

class ChatMessage {
  const ChatMessage(this.text, {required this.fromUser});

  final String text;
  final bool fromUser;
}

abstract interface class UniBotRepository {
  Future<String> ask(
    List<ChatMessage> history, {
    required String service,
    String? paperId,
  });
}

class SupabaseUniBotRepository implements UniBotRepository {
  SupabaseUniBotRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> ask(
    List<ChatMessage> history, {
    required String service,
    String? paperId,
  }) async {
    final response = await _client.functions.invoke(
      'unibot',
      body: {
        'service': service,
        'language': LanguageController.language.value,
        'paperId': paperId,
        'messages': [
          for (final message in history)
            {
              'role': message.fromUser ? 'user' : 'assistant',
              'content': message.text,
            },
        ],
      },
    );
    return (response.data as Map<String, dynamic>)['answer'] as String;
  }
}
