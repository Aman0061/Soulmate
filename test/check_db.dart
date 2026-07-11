// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

void main() async {
  // Read .env file manually
  final envFile = File('.env');
  final lines = await envFile.readAsLines();
  String? url;
  String? anonKey;
  for (var line in lines) {
    if (line.contains('SUPABASE_URL')) url = line.split('=')[1].trim();
    if (line.contains('SUPABASE_ANON_KEY')) anonKey = line.split('=')[1].trim();
  }

  print('Database URL: $url');

  final client = HttpClient();

  // 1. Fetch couples
  try {
    final uri = Uri.parse('$url/rest/v1/couples?select=*');
    final request = await client.getUrl(uri);
    request.headers.add('apikey', anonKey!);
    request.headers.add('Authorization', 'Bearer $anonKey');
    
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    final data = jsonDecode(body);
    print('\n=== COUPLES (${data.length}) ===');
    for (var c in data) {
      print('Couple: $c');
    }
  } catch (e) {
    print('Error couples: $e');
  }

  // 2. Fetch moments
  try {
    final uri = Uri.parse('$url/rest/v1/moments?select=*');
    final request = await client.getUrl(uri);
    request.headers.add('apikey', anonKey!);
    request.headers.add('Authorization', 'Bearer $anonKey');
    
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    final data = jsonDecode(body);
    print('\n=== MOMENTS (${data is List ? data.length : 0}) ===');
    if (data is List) {
      for (var m in data) {
        print('Moment: $m');
      }
    } else {
      print('Response: $data');
    }
  } catch (e) {
    print('Error moments: $e');
  }

  client.close();
  exit(0);
}
