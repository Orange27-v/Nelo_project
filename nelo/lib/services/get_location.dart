import 'dart:convert';
import 'dart:io';

class LocationService {
  final HttpClient _client = HttpClient()..autoUncompress = true;
  static const String _baseUrl = 'https://nga-states-lga.onrender.com';

  static const List<String> _fallbackStates = [
    'Abia', 'Adamawa', 'Akwa Ibom', 'Anambra', 'Bauchi', 'Bayelsa', 'Benue', 
    'Borno', 'Cross River', 'Delta', 'Ebonyi', 'Edo', 'Ekiti', 'Enugu', 
    'Gombe', 'Imo', 'Jigawa', 'Kaduna', 'Kano', 'Katsina', 'Kebbi', 'Kogi', 
    'Kwara', 'Lagos', 'Nasarawa', 'Niger', 'Ogun', 'Ondo', 'Osun', 'Oyo', 
    'Plateau', 'Rivers', 'Sokoto', 'Taraba', 'Yobe', 'Zamfara', 'FCT'
  ];

  static const Map<String, List<String>> _fallbackLgas = {
    'Lagos': [
      'Agege', 'Ajeromi-Ifelodun', 'Alimosho', 'Amuwo-Odofin', 'Apapa', 'Badagry',
      'Epe', 'Eti-Osa', 'Ibeju-Lekki', 'Ifako-Ijaiye', 'Ikeja', 'Ikorodu',
      'Kosofe', 'Lagos Island', 'Lagos Mainland', 'Mushin', 'Ojo', 'Oshodi-Isolo',
      'Shomolu', 'Surulere'
    ],
    'Abuja': ['Abaji', 'Bwari', 'Gwagwalada', 'Kuje', 'Kwali', 'Municipal Area Council'],
    'FCT': ['Abaji', 'Bwari', 'Gwagwalada', 'Kuje', 'Kwali', 'Municipal Area Council'],
  };

  Future<List<String>> fetchStates() async {
    try {
      final request = await _client.getUrl(Uri.parse('$_baseUrl/fetch'))
          .timeout(const Duration(seconds: 5));
      request.headers.set(HttpHeaders.contentTypeHeader, "application/json; charset=UTF-8");
      final response = await request.close();
      
      if (response.statusCode == 200) {
        final content = await response.transform(utf8.decoder).join();
        final List<dynamic> data = json.decode(content);
        return data.cast<String>();
      }
      return _fallbackStates;
    } catch (e) {
      return _fallbackStates;
    }
  }

  Future<List<String>> fetchLGAs(String state) async {
    try {
      final request = await _client.getUrl(Uri.parse('$_baseUrl/?state=$state'))
          .timeout(const Duration(seconds: 5));
      request.headers.set(HttpHeaders.contentTypeHeader, "application/json; charset=UTF-8");
      final response = await request.close();
      
      if (response.statusCode == 200) {
        final content = await response.transform(utf8.decoder).join();
        final List<dynamic> data = json.decode(content);
        if (data.isNotEmpty) {
          return data.cast<String>();
        }
      }
      return _fallbackLgas[state] ?? [];
    } catch (e) {
      return _fallbackLgas[state] ?? [];
    }
  }
}
