import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Deployed Vercel Production URL
  static const String defaultBaseUrl = 'https://backend-theta-seven-40.vercel.app';

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_base_url') ?? defaultBaseUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', url.replaceAll(RegExp(r'/+$'), ''));
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  static Future<String> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_role') ?? 'user';
  }

  static Future<void> saveSession(String token, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_name', user['name'] ?? 'User');
    await prefs.setString('user_mobile', user['mobile'] ?? '');
    await prefs.setString('user_role', user['role'] ?? 'user');
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_name');
    await prefs.remove('user_mobile');
    await prefs.remove('user_role');
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String mobile,
    required String password,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'mobile': mobile, 'password': password}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await saveSession(data['token'], data['user']);
      return data;
    }
    throw Exception(data['error'] ?? 'Registration failed');
  }

  static Future<Map<String, dynamic>> login({
    required String mobile,
    required String password,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'mobile': mobile, 'password': password}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      await saveSession(data['token'], data['user']);
      return data;
    }
    throw Exception(data['error'] ?? 'Login failed');
  }

  static Future<Map<String, dynamic>> syncCallLogs(List<Map<String, dynamic>> logs) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.post(
      Uri.parse('$baseUrl/api/call-logs/sync'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'logs': logs}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    throw Exception(data['error'] ?? 'Sync failed');
  }

  static Future<List<Map<String, dynamic>>> fetchUsers() async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.get(
      Uri.parse('$baseUrl/api/users'),
      headers: {'Authorization': 'Bearer $token'},
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return List<Map<String, dynamic>>.from(data['users'] ?? []);
    }
    throw Exception(data['error'] ?? 'Failed to fetch users');
  }

  static Future<List<Map<String, dynamic>>> fetchCallLogs({
    String type = 'ALL',
    String search = '',
    int? userId,
    String? date,
  }) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final uri = Uri.parse('$baseUrl/api/call-logs').replace(queryParameters: {
      if (type != 'ALL') 'type': type,
      if (search.isNotEmpty) 'search': search,
      if (userId != null) 'user_id': userId.toString(),
      if (date != null && date.isNotEmpty) 'date': date,
      'limit': '250',
    });

    final res = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return List<Map<String, dynamic>>.from(data['logs'] ?? []);
    }
    throw Exception(data['error'] ?? 'Failed to fetch call logs');
  }

  static Future<Map<String, dynamic>> syncContacts(List<Map<String, dynamic>> contacts) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.post(
      Uri.parse('$baseUrl/api/contacts/sync'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'contacts': contacts}),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    throw Exception(data['error'] ?? 'Contact sync failed');
  }

  static Future<List<Map<String, dynamic>>> fetchContacts({
    String search = '',
    int? userId,
  }) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final uri = Uri.parse('$baseUrl/api/contacts').replace(queryParameters: {
      if (search.isNotEmpty) 'search': search,
      if (userId != null) 'user_id': userId.toString(),
      'limit': '300',
    });

    final res = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return List<Map<String, dynamic>>.from(data['contacts'] ?? []);
    }
    throw Exception(data['error'] ?? 'Failed to fetch contacts');
  }

  static Future<List<Map<String, dynamic>>> fetchParlours({
    double? lat,
    double? lng,
    double radiusKm = 20,
    bool showAll = false,
    String category = 'All',
    String search = '',
  }) async {
    final baseUrl = await getBaseUrl();
    final uri = Uri.parse('$baseUrl/api/parlours').replace(queryParameters: {
      if (lat != null) 'lat': lat.toString(),
      if (lng != null) 'lng': lng.toString(),
      'radius': radiusKm.toString(),
      if (showAll) 'all': 'true',
      if (category != 'All') 'category': category,
      if (search.isNotEmpty) 'search': search,
    });

    final res = await http.get(uri);
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return List<Map<String, dynamic>>.from(data['parlours'] ?? []);
    }
    throw Exception(data['error'] ?? 'Failed to load parlours');
  }

  static Future<Map<String, dynamic>> createBooking({
    required int parlourId,
    required String servicesSummary,
    required String dateLabel,
    required String timeSlot,
    required int totalAmount,
  }) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.post(
      Uri.parse('$baseUrl/api/bookings'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'parlour_id': parlourId,
        'services_summary': servicesSummary,
        'date_label': dateLabel,
        'time_slot': timeSlot,
        'total_amount': totalAmount,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data['booking'] as Map<String, dynamic>;
    }
    throw Exception(data['error'] ?? 'Booking failed');
  }

  static Future<List<Map<String, dynamic>>> fetchBookings() async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.get(
      Uri.parse('$baseUrl/api/bookings'),
      headers: {'Authorization': 'Bearer $token'},
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return List<Map<String, dynamic>>.from(data['bookings'] ?? []);
    }
    throw Exception(data['error'] ?? 'Failed to load bookings');
  }

  static Future<void> cancelBooking(int bookingId) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.patch(
      Uri.parse('$baseUrl/api/bookings/$bookingId/cancel'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      throw Exception(data['error'] ?? 'Failed to cancel booking');
    }
  }

  static Future<Map<String, dynamic>> registerParlour({
    required String name,
    required String tagline,
    required String address,
    required String city,
    required String phone,
    required String category,
    required double latitude,
    required double longitude,
    required List<Map<String, dynamic>> services,
  }) async {
    final baseUrl = await getBaseUrl();
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.post(
      Uri.parse('$baseUrl/api/parlours'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'tagline': tagline,
        'address': address,
        'city': city,
        'phone': phone,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'services': services,
      }),
    );
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data['parlour'] as Map<String, dynamic>;
    }
    throw Exception(data['error'] ?? 'Failed to register parlour');
  }
}
