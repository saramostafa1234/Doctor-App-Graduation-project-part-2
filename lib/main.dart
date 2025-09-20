import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:developer'; // Import for logging
import 'Report/report_list_screen.dart';

// --- Global Variables and Constants ---
const String baseUrl =
    'http://aspiqup.runasp.net'; // Corrected to lowerCamelCase

// --- Color Constants ---
class AppColors {
  static const Color primaryBlueColor = Color(0xFF2C73D9); // Updated blue
  static const Color primaryBlueDarkColor = Color(0xFF060E1E);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color cardColor = Colors.white;
  static const Color textPrimaryColor = Color(0xFF2C3E50);
  static const Color textSecondaryColor = Color(0xFF7F8C8D);
  static const Color greenColor = Color(0xFF63D391);
  static const Color redColor = Color(0xFFE57373);
  static const Color orangeColor = Color(0xFFFFB74D);
  static const Color amberColor = Color(0xFFFFCA28);
}

// --- Main Application Widget ---
void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Doctor App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Cairo', // Set Cairo as the default font for the whole app
        scaffoldBackgroundColor: AppColors.backgroundColor,
      ),
      home: SplashScreen(), // Set SplashScreen as the home
    );
  }
}

// --- Data Models ---

// Model for Doctor Login Request
class DoctorLoginRequest {
  final String email;
  final String password;

  DoctorLoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() {
    return {'email': email, 'password': password};
  }
}

// Model for Login Response
class LoginResponse {
  final String token;

  LoginResponse({required this.token});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(token: json['token']);
  }
}

// Model for Child Account (from my-children endpoint)
class ChildAccount {
  final String? id;
  final String? name;
  final String? surname;
  final String? email;
  final String? birthDate;
  final bool? hasCompletedAssessment;
  final String? image_;

  ChildAccount({
    this.id,
    this.name,
    this.surname,
    this.email,
    this.birthDate,
    this.hasCompletedAssessment,
    this.image_,
  });

  factory ChildAccount.fromJson(Map<String, dynamic> json) {
    log('Parsing ChildAccount from JSON: $json');
    return ChildAccount(
      id: json['id'] as String?,
      name: json['name_'] as String?,
      surname: json['surname'] as String?,
      email: json['email'] as String?,
      birthDate: json['birthDate'] as String?,
      hasCompletedAssessment: json['hasCompletedAssessment'] as bool?,
      image_: json['image_'] as String?,
    );
  }
}

// Model for Session (nested within Group) - from doctor/my-children
class Session {
  final int childSessionsId;
  final int value;
  final int done;
  final bool isPrioritized;
  final String? forcedDisplayAt;
  final bool manuallyAddedByDoctor;
  final String title;
  final String description;
  final int typeId;
  final int? groupId;
  final String? doctorNote;

  Session({
    required this.childSessionsId,
    required this.value,
    required this.done,
    required this.isPrioritized,
    this.forcedDisplayAt,
    required this.manuallyAddedByDoctor,
    required this.title,
    required this.description,
    required this.typeId,
    this.groupId,
    this.doctorNote,
  });

  factory Session.fromJson(Map<String, dynamic> json) {
    log('Parsing Session from JSON: $json');
    return Session(
      childSessionsId: json['child_Sessions_ID'] as int,
      value: json['value'] as int,
      done: json['done'] as int,
      isPrioritized: json['isPrioritized'] as bool,
      forcedDisplayAt: json['forcedDisplayAt'] as String?,
      manuallyAddedByDoctor: json['manuallyAddedByDoctor'] as bool,
      doctorNote: json['doctorNote'] as String?,
      title: json['title'] as String,
      description: json['description'] as String,
      typeId: json['type_Id_'] as int,
      groupId: json['group_id'] as int?,
    );
  }
}

// Model for Group (nested within ChildData)
class ChildGroup {
  final int? groupId;
  final String groupName;
  final int doneCount;
  final int totalCount;
  final List<Session> sessions;

  ChildGroup({
    this.groupId,
    required this.groupName,
    required this.doneCount,
    required this.totalCount,
    required this.sessions,
  });

  factory ChildGroup.fromJson(Map<String, dynamic> json) {
    log('Parsing ChildGroup from JSON: $json');
    List<dynamic> sessionsListJson = [];
    if (json['sessions'] is Map &&
        (json['sessions'] as Map).containsKey('\$values')) {
      sessionsListJson = json['sessions']['\$values'] as List;
    } else if (json['sessions'] is List) {
      sessionsListJson = json['sessions'] as List;
    }

    List<Session> sessions = sessionsListJson
        .map((i) => Session.fromJson(i as Map<String, dynamic>))
        .toList();

    return ChildGroup(
      groupId: json['groupId'] as int?,
      groupName: json['groupName'] as String,
      doneCount: json['doneCount'] as int,
      totalCount: json['totalCount'] as int,
      sessions: sessions,
    );
  }
}

// Model for a single Child's data including their account and groups
class ChildData {
  final ChildAccount? account;
  final List<ChildGroup> groups;

  ChildData({this.account, required this.groups});

  factory ChildData.fromJson(Map<String, dynamic> json) {
    log('Parsing ChildData from JSON: $json');
    final Map<String, dynamic>? accountJson =
        json['account'] as Map<String, dynamic>?;
    final ChildAccount? account = accountJson != null
        ? ChildAccount.fromJson(accountJson)
        : null;

    List<dynamic> groupsListJson = [];
    final dynamic groupsRaw = json['groups'];
    if (groupsRaw is Map && groupsRaw.containsKey('\$values')) {
      groupsListJson = groupsRaw['\$values'] as List;
    } else if (groupsRaw is List) {
      groupsListJson = groupsRaw;
    }

    List<ChildGroup> groups = groupsListJson
        .map((i) => ChildGroup.fromJson(i as Map<String, dynamic>))
        .toList();

    return ChildData(account: account, groups: groups);
  }
}

// --- New Data Models for Child Plan ---

// Model for Session from /doctor/child-plan/{childId} endpoint
class ChildPlanSession {
  final int sessionId;
  final String title;
  final String description;
  final int typeId;
  final int? groupId;
  final int done;
  final bool? isPrioritized;
  final String? forcedDisplayAt;
  // Removed doctorNote as per request

  ChildPlanSession({
    required this.sessionId,
    required this.title,
    required this.description,
    required this.typeId,
    this.groupId,
    required this.done,
    this.isPrioritized,
    this.forcedDisplayAt,
    // Removed doctorNote from constructor
  });

  factory ChildPlanSession.fromJson(Map<String, dynamic> json) {
    log('Parsing ChildPlanSession from JSON: $json');
    return ChildPlanSession(
      sessionId: json['session_ID'] as int,
      title: json['title'] as String,
      description: json['description'] as String,
      typeId: json['type_Id_'] as int,
      groupId: json['group_id'] as int?,
      done: json['done'] as int,
      isPrioritized: json['isPrioritized'] as bool?,
      forcedDisplayAt: json['forcedDisplayAt'] as String?,
      // Removed doctorNote from parsing
    );
  }
}

// Model for Group Progress from /doctor/child-plan/{childId} endpoint
class GroupProgressItem {
  final int? groupId;
  final int completedCount;
  final int totalCount;

  GroupProgressItem({
    this.groupId,
    required this.completedCount,
    required this.totalCount,
  });

  factory GroupProgressItem.fromJson(Map<String, dynamic> json) {
    log('Parsing GroupProgressItem from JSON: $json');
    return GroupProgressItem(
      groupId: json['groupId'] as int?,
      completedCount: json['completedCount'] as int,
      totalCount: json['totalCount'] as int,
    );
  }
}

// Main response model for /doctor/child-plan/{childId}
class ChildPlanResponse {
  final List<ChildPlanSession> sessions;
  final List<GroupProgressItem> groupProgress;

  ChildPlanResponse({required this.sessions, required this.groupProgress});

  factory ChildPlanResponse.fromJson(Map<String, dynamic> json) {
    log('Parsing ChildPlanResponse from JSON: $json');
    List<dynamic> sessionsListJson = [];
    final dynamic sessionsRaw = json['sessions'];
    if (sessionsRaw is Map && sessionsRaw.containsKey('\$values')) {
      sessionsListJson = sessionsRaw['\$values'] as List;
    } else if (sessionsRaw is List) {
      sessionsListJson = sessionsRaw;
    }

    List<dynamic> groupProgressListJson = [];
    final dynamic groupProgressRaw = json['groupProgress'];
    if (groupProgressRaw is Map && groupProgressRaw.containsKey('\$values')) {
      groupProgressListJson = groupProgressRaw['\$values'] as List;
    } else if (groupProgressRaw is List) {
      groupProgressListJson = groupProgressRaw;
    }

    List<ChildPlanSession> sessions = sessionsListJson
        .map((i) => ChildPlanSession.fromJson(i as Map<String, dynamic>))
        .toList();

    List<GroupProgressItem> groupProgress = groupProgressListJson
        .map((i) => GroupProgressItem.fromJson(i as Map<String, dynamic>))
        .toList();

    return ChildPlanResponse(sessions: sessions, groupProgress: groupProgress);
  }
}

// Model for available sessions (from /doctor/doctor/available-sessions/{childId})
class AvailableSession {
  final int sessionId;
  final String sessionName;

  AvailableSession({required this.sessionId, required this.sessionName});

  factory AvailableSession.fromJson(Map<String, dynamic> json) {
    log('Parsing AvailableSession from JSON: $json');
    return AvailableSession(
      sessionId: json['sessionId'] as int,
      sessionName: json['sessionName'] as String,
    );
  }
}

// Model for Modify Session Request (used for add/remove/prioritize/remove-prioritization)
class ModifySessionRequest {
  final String childId;
  final int sessionId;

  ModifySessionRequest({required this.childId, required this.sessionId});

  Map<String, dynamic> toJson() {
    return {'childId': childId, 'sessionId': sessionId};
  }
}

// New model for Update Session Status Request
class UpdateSessionStatusRequest {
  final String childId;
  final int sessionId;
  final bool done;

  UpdateSessionStatusRequest({
    required this.childId,
    required this.sessionId,
    required this.done,
  });

  Map<String, dynamic> toJson() {
    return {'childId': childId, 'sessionId': sessionId, 'done': done};
  }
}

// --- API Service -
class ApiService {
  // Method to handle doctor login
  Future<LoginResponse?> loginDoctor(String email, String password) async {
    log('Attempting login for email: $email');
    final url = Uri.parse('$baseUrl/api/auth/login-doctor'); // Use baseUrl
    final headers = {'Content-Type': 'application/json'};
    final body = jsonEncode(
      DoctorLoginRequest(email: email, password: password).toJson(),
    );
    log('Login Request Body: $body');

    try {
      final response = await http.post(url, headers: headers, body: body);
      log('Login Response Status: ${response.statusCode}');
      log('Login Response Body: ${response.body}');
      log('Login Response Headers: ${response.headers}');

      if (response.statusCode == 200) {
        return LoginResponse.fromJson(jsonDecode(response.body));
      } else {
        log('Login failed: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      log('Error during login: $e');
      return null;
    }
  }

  // Method to fetch children for a doctor
  Future<List<ChildData>?> fetchChildrenForDoctor(String token) async {
    log('Attempting to fetch children with token: $token');
    final url = Uri.parse('$baseUrl/doctor/my-children'); // Use baseUrl
    final headers = {'accept': '*/*', 'Authorization': 'Bearer $token'};
    log('Fetch Children Request URL: $url');
    log('Fetch Children Request Headers: $headers');

    try {
      final response = await http.get(url, headers: headers);
      log('Fetch Children Response Status: ${response.statusCode}');
      log('Fetch Children Response Body: ${response.body}');
      log('Fetch Children Response Headers: ${response.headers}');

      if (response.statusCode == 200) {
        final decodedBody = jsonDecode(response.body);
        log('Decoded Children Response Body Type: ${decodedBody.runtimeType}');

        List<dynamic>? jsonList;

        // Check if the decoded body is a Map and contains the "$values" key
        if (decodedBody is Map && decodedBody.containsKey('\$values')) {
          jsonList = decodedBody['\$values'] as List?;
        } else if (decodedBody is List) {
          jsonList = decodedBody;
        } else {
          log('Unexpected response format for children data: ${response.body}');
          return null;
        }

        if (jsonList != null) {
          log('Mapping ${jsonList.length} children items.');
          return jsonList
              .map((json) => ChildData.fromJson(json as Map<String, dynamic>))
              .toList();
        } else {
          log(
            'No children data found under "\$values" key or "\$values" was null. Returning empty list.',
          );
          return [];
        }
      } else {
        log(
          'Failed to load children: Status ${response.statusCode}. Body: ${response.body}',
        );
        return null;
      }
    } catch (e) {
      log(
        'Error fetching children: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      return null;
    }
  }

  // New method to fetch child's plan
  Future<ChildPlanResponse?> fetchChildPlan(
    String childId,
    String token,
  ) async {
    log('Attempting to fetch child plan for childId: $childId');
    final url = Uri.parse('$baseUrl/doctor/child-plan/$childId'); // Use baseUrl
    final headers = {'accept': '*/*', 'Authorization': 'Bearer $token'};
    log('Fetch Child Plan Request URL: $url');
    log('Fetch Child Plan Request Headers: $headers');

    try {
      final response = await http.get(url, headers: headers);
      log('Fetch Child Plan Response Status: ${response.statusCode}');
      log('Fetch Child Plan Response Body: ${response.body}');
      log('Fetch Child Plan Response Headers: ${response.headers}');

      if (response.statusCode == 200) {
        final decodedBody = jsonDecode(response.body);
        log(
          'Decoded Child Plan Response Body Type: ${decodedBody.runtimeType}',
        );
        return ChildPlanResponse.fromJson(decodedBody as Map<String, dynamic>);
      } else {
        log(
          'Failed to load child plan: Status ${response.statusCode}. Body: ${response.body}',
        );
        return null;
      }
    } catch (e) {
      log(
        'Error fetching child plan: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      return null;
    }
  }

  // Method to prioritize a session
  Future<bool> prioritizeSession(
    String childId,
    int sessionId,
    String token,
  ) async {
    log(
      'Attempting to prioritize session. ChildId: $childId, SessionId: $sessionId',
    );
    final url = Uri.parse('$baseUrl/doctor/prioritize-session'); // Use baseUrl
    final headers = {
      'accept': '*/*',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final body = jsonEncode(
      ModifySessionRequest(childId: childId, sessionId: sessionId).toJson(),
    );
    log('Prioritize Session Request Body: $body');

    try {
      final response = await http.post(url, headers: headers, body: body);
      log('Prioritize Session Response Status: ${response.statusCode}');
      log('Prioritize Session Response Body: ${response.body}');
      log('Prioritize Session Response Headers: ${response.headers}');

      if (response.statusCode == 200) {
        return true;
      } else {
        log(
          'Prioritize session failed: Status ${response.statusCode}. Body: ${response.body}',
        );
        final errorResponse = jsonDecode(response.body);
        if (errorResponse is Map && errorResponse.containsKey('message')) {
          throw Exception(errorResponse['message']);
        }
        return false;
      }
    } catch (e) {
      log(
        'Error prioritizing session: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      throw e;
    }
  }

  // Method to remove prioritization from a session
  Future<bool> removePrioritization(
    String childId,
    int sessionId,
    String token,
  ) async {
    log(
      'Attempting to remove prioritization. ChildId: $childId, SessionId: $sessionId',
    );
    final url = Uri.parse(
      '$baseUrl/doctor/remove-prioritization',
    ); // Use baseUrl
    final headers = {
      'accept': '*/*',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final body = jsonEncode(
      ModifySessionRequest(childId: childId, sessionId: sessionId).toJson(),
    );
    log('Remove Prioritization Request Body: $body');

    try {
      final response = await http.post(url, headers: headers, body: body);
      log('Remove Prioritization Response Status: ${response.statusCode}');
      log('Remove Prioritization Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return true;
      } else {
        log(
          'Remove prioritization failed: Status ${response.statusCode}. Body: ${response.body}',
        );
        return false;
      }
    } catch (e) {
      log(
        'Error removing prioritization: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      return false;
    }
  }

  // New method to fetch available sessions for a child
  Future<List<AvailableSession>?> fetchAvailableSessions(
    String childId,
    String token,
  ) async {
    log('Attempting to fetch available sessions for childId: $childId');
    final url = Uri.parse(
      '$baseUrl/doctor/doctor/available-sessions/$childId',
    ); // Use baseUrl
    final headers = {'accept': '*/*', 'Authorization': 'Bearer $token'};
    log('Fetch Available Sessions Request URL: $url');

    try {
      final response = await http.get(url, headers: headers);
      log('Fetch Available Sessions Response Status: ${response.statusCode}');
      log('Fetch Available Sessions Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final decodedBody = jsonDecode(response.body);
        log('Decoded Available Sessions Body Type: ${decodedBody.runtimeType}');

        List<dynamic>? jsonList;
        if (decodedBody is Map && decodedBody.containsKey('\$values')) {
          jsonList = decodedBody['\$values'] as List?;
        } else if (decodedBody is List) {
          jsonList = decodedBody;
        } else {
          log(
            'Unexpected response format for available sessions: ${response.body}',
          );
          return null;
        }

        if (jsonList != null) {
          return jsonList
              .map(
                (json) =>
                    AvailableSession.fromJson(json as Map<String, dynamic>),
              )
              .toList();
        } else {
          log(
            'No available sessions data found under "\$values" key or "\$values" was null. Returning empty list.',
          );
          return [];
        }
      } else {
        log(
          'Failed to load available sessions: Status ${response.statusCode}. Body: ${response.body}',
        );
        return null;
      }
    } catch (e) {
      log(
        'Error fetching available sessions: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      return null;
    }
  }

  // New method to add a session to child plan
  Future<bool> addSessionToChildPlan(
    String childId,
    int sessionId,
    String token,
  ) async {
    log('Attempting to add session. ChildId: $childId, SessionId: $sessionId');
    final url = Uri.parse('$baseUrl/doctor/doctor/add-session'); // Use baseUrl
    final headers = {
      'accept': '*/*',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final body = jsonEncode(
      ModifySessionRequest(childId: childId, sessionId: sessionId).toJson(),
    );
    log('Add Session Request Body: $body');

    try {
      final response = await http.post(url, headers: headers, body: body);
      log('Add Session Response Status: ${response.statusCode}');
      log('Add Session Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return true;
      } else {
        log(
          'Add session failed: Status ${response.statusCode}. Body: ${response.body}',
        );
        final errorResponse = jsonDecode(response.body);
        if (errorResponse is Map && errorResponse.containsKey('message')) {
          throw Exception(errorResponse['message']);
        }
        return false;
      }
    } catch (e) {
      log('Error adding session: $e', error: e, stackTrace: StackTrace.current);
      throw e;
    }
  }

  // New method to remove a session from child plan
  Future<bool> removeSessionFromChildPlan(
    String childId,
    int sessionId,
    String token,
  ) async {
    log(
      'Attempting to remove session. ChildId: $childId, SessionId: $sessionId',
    );
    final url = Uri.parse(
      '$baseUrl/doctor/doctor/remove-session',
    ); // Use baseUrl
    final headers = {
      'accept': '*/*',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final body = jsonEncode(
      ModifySessionRequest(childId: childId, sessionId: sessionId).toJson(),
    );
    log('Remove Session Request Body: $body');

    try {
      final response = await http.post(url, headers: headers, body: body);
      log('Remove Session Response Status: ${response.statusCode}');
      log('Remove Session Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return true;
      } else {
        log(
          'Remove session failed: Status ${response.statusCode}. Body: ${response.body}',
        );
        return false;
      }
    } catch (e) {
      log(
        'Error removing session: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      return false;
    }
  }

  // New method to update session status (done/not done)
  Future<bool> updateSessionStatus(
    String childId,
    int sessionId,
    bool done,
    String token,
  ) async {
    log(
      'Attempting to update session status. ChildId: $childId, SessionId: $sessionId, Done: $done',
    );
    final url = Uri.parse(
      '$baseUrl/doctor/doctor/update-session-status',
    ); // Use baseUrl
    final headers = {
      'accept': '*/*',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    final body = jsonEncode(
      UpdateSessionStatusRequest(
        childId: childId,
        sessionId: sessionId,
        done: done,
      ).toJson(),
    );
    log('Update Session Status Request Body: $body');

    try {
      final response = await http.post(url, headers: headers, body: body);
      log('Update Session Status Response Status: ${response.statusCode}');
      log('Update Session Status Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return true;
      } else {
        log(
          'Update session status failed: Status ${response.statusCode}. Body: ${response.body}',
        );
        final errorResponse = jsonDecode(response.body);
        if (errorResponse is Map && errorResponse.containsKey('message')) {
          throw Exception(errorResponse['message']);
        }
        return false;
      }
    } catch (e) {
      log(
        'Error updating session status: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      throw e;
    }
  }

  // Method to save JWT token to shared preferences
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
    log('Token saved to SharedPreferences.');
  }

  // Method to retrieve JWT token from shared preferences
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    log(
      'Retrieved token from SharedPreferences: ${token != null ? 'Exists' : 'Null'}',
    );
    return token;
  }

  // Method to clear JWT token from shared preferences (logout)
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    log('Token cleared from SharedPreferences.');
  }

  // Fetch doctor info
  Future<DoctorInfo?> fetchDoctorInfo(String token) async {
    final url = Uri.parse('$baseUrl/doctor/doctor-info');
    final headers = {'accept': '*/*', 'Authorization': 'Bearer $token'};
    try {
      final response = await http.get(url, headers: headers);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return DoctorInfo.fromJson(decoded);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  // New: Open Type 3 Session
  Future<bool> openType3Session(String childId, String token) async {
    final url = Uri.parse('$baseUrl/doctor/open-type3session');
    final headers = {
      'accept': '*/*',
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
    final body = jsonEncode({'childId': childId});
    try {
      final response = await http.post(url, headers: headers, body: body);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // New: Open First Type 3 Test
  Future<Map<String, dynamic>?> openFirstType3Test(
    String childId,
    String token,
  ) async {
    final url = Uri.parse('$baseUrl/doctor/open-first-type3-test');
    final headers = {
      'accept': '*/*',
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
    final body = jsonEncode({'childId': childId});
    try {
      final response = await http.post(url, headers: headers, body: body);
      return {'statusCode': response.statusCode, 'body': response.body};
    } catch (e) {
      return null;
    }
  }
}

// --- Login Screen ---

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  String? _errorMessage;
  bool _rememberMe = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
  }

  void _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('remember_me') ?? false;
    if (rememberMe) {
      final savedEmail = prefs.getString('remembered_email') ?? '';
      final savedPassword = prefs.getString('remembered_password') ?? '';
      setState(() {
        _rememberMe = true;
        _emailController.text = savedEmail;
        _passwordController.text = savedPassword;
      });
    }
  }

  void _handleLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final email = _emailController.text;
    final password = _passwordController.text;

    final response = await _apiService.loginDoctor(email, password);

    setState(() {
      _isLoading = false;
    });

    if (response != null) {
      await _apiService.saveToken(response.token);
      if (_rememberMe) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('remember_me', true);
        await prefs.setString('remembered_email', email);
        await prefs.setString('remembered_password', password);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('remember_me', false);
        await prefs.remove('remembered_email');
        await prefs.remove('remembered_password');
      }
      log('Login successful. Navigating to ChildrenListScreen.');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => ChildrenListScreen()),
      );
    } else {
      log('Login failed. Displaying error message.');
      setState(() {
        _errorMessage = 'Invalid email or password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(height: 32), // Less space above logo
                // App Logo (aspiq_logo.png)
                Container(
                  width: 120,
                  height: 120,
                  alignment: Alignment.center,
                  child: Image.asset(
                    'assets/img/aspiq_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                SizedBox(height: 16), // Less space below logo
                Center(
                  child: Text(
                    'تسجيل دخول',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                SizedBox(height: 32),
                // Email Input Field
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      hintText: 'أدخل بريدك الإلكتروني',
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: AppColors.primaryBlueColor,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      labelStyle: TextStyle(
                        color: AppColors.textSecondaryColor,
                      ),
                      hintStyle: TextStyle(
                        color: AppColors.textSecondaryColor.withOpacity(0.7),
                      ),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                SizedBox(height: 20),
                // Password Input Field
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'كلمة السر',
                      hintText: 'أدخل كلمة السر',
                      prefixIcon: Icon(
                        Icons.lock_outline,
                        color: AppColors.primaryBlueColor,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      labelStyle: TextStyle(
                        color: AppColors.textSecondaryColor,
                      ),
                      hintStyle: TextStyle(
                        color: AppColors.textSecondaryColor.withOpacity(0.7),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.textSecondaryColor,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),
                ),
                // Remember Me Checkbox (right aligned, under password)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0, right: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'تذكرني',
                        style: TextStyle(
                          color: AppColors.textSecondaryColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (value) {
                          setState(() {
                            _rememberMe = value ?? false;
                          });
                        },
                        activeColor: AppColors.primaryBlueColor,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),
                // Display error message if any
                if (_errorMessage != null)
                  Container(
                    margin: EdgeInsets.only(bottom: 20),
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: Colors.red, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                // Login Button
                _isLoading
                    ? Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlueColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'تسجيل دخول',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                SizedBox(height: 60),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Children List Screen ---

class ChildrenListScreen extends StatefulWidget {
  @override
  _ChildrenListScreenState createState() => _ChildrenListScreenState();
}

class _ChildrenListScreenState extends State<ChildrenListScreen> {
  final ApiService _apiService = ApiService();
  List<ChildData>? _children;
  bool _isLoading = true;
  String? _errorMessage;
  String? _doctorName;

  @override
  void initState() {
    super.initState();
    _fetchDoctorAndChildren();
  }

  void _fetchDoctorAndChildren() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      setState(() {
        _errorMessage = 'Authentication token not found. Please log in again.';
        _isLoading = false;
      });
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (context) => LoginScreen()));
      return;
    }
    // Fetch doctor info
    final doctorInfo = await _apiService.fetchDoctorInfo(token);
    // Fetch children
    final children = await _apiService.fetchChildrenForDoctor(token);
    setState(() {
      _isLoading = false;
      _doctorName = doctorInfo?.docName;
      if (children != null) {
        _children = children;
      } else {
        _errorMessage = 'Failed to load children data. Please try again later.';
      }
    });
  }

  void _handleLogout() async {
    await _apiService.clearToken();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (context) => LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: null,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.primaryBlueColor,
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: AppColors.primaryBlueColor),
            onPressed: () async {
              final token = await _apiService.getToken();
              if (token != null && token.isNotEmpty) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => EditProfileScreen(authToken: token),
                  ),
                );
              }
            },
            tooltip: 'تعديل الملف الشخصي',
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryBlueColor,
                ),
              ),
            )
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red, fontSize: 18),
                ),
              ),
            )
          : _children == null || _children!.isEmpty
          ? Center(
              child: Text(
                'لا توجد أطفال مسجلين لهذا الطبيب',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondaryColor,
                ),
              ),
            )
          : Column(
              children: [
                if (_doctorName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12.0, bottom: 8.0),
                    child: Center(
                      child: Text(
                        'مرحبا دكتور $_doctorName',
                        style: TextStyle(
                          color: AppColors.primaryBlueColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: ListView.builder(
                      itemCount: _children!.length,
                      itemBuilder: (context, index) {
                        final ChildData child = _children![index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 18.0),
                          decoration: BoxDecoration(
                            color: AppColors.cardColor,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryBlueColor.withOpacity(
                                  0.07,
                                ),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            (child.account != null &&
                                                    child.account!.name !=
                                                        null &&
                                                    child
                                                        .account!
                                                        .name!
                                                        .isNotEmpty &&
                                                    child.account!.name !=
                                                        'string')
                                                ? 'اسم الطفل : ${child.account!.name}'
                                                : 'اسم الطفل : ${index + 1}',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black,
                                            ),
                                            textAlign: TextAlign.right,
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            'عدد المجموعات: ${child.groups.length}',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color:
                                                  AppColors.textSecondaryColor,
                                            ),
                                            textAlign: TextAlign.right,
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 18),
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryBlueColor
                                            .withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(30),
                                        border: Border.all(
                                          color: AppColors.primaryBlueColor
                                              .withOpacity(0.15),
                                          width: 2,
                                        ),
                                      ),
                                      child:
                                          (child.account != null &&
                                              child.account!.image_ != null &&
                                              child.account!.image_!.isNotEmpty)
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(30),
                                              child: Image.network(
                                                child.account!.image_!,
                                                fit: BoxFit.cover,
                                                width: 60,
                                                height: 60,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) => Icon(
                                                      Icons.child_care,
                                                      color: AppColors
                                                          .primaryBlueColor,
                                                      size: 32,
                                                    ),
                                              ),
                                            )
                                          : Icon(
                                              Icons.child_care,
                                              color: AppColors.primaryBlueColor,
                                              size: 32,
                                            ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 40,
                                        child: ElevatedButton(
                                          onPressed: () {
                                            if (child.account?.id != null &&
                                                child.account!.id!.isNotEmpty &&
                                                child.account!.id! !=
                                                    'string') {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      ChildDetailsScreen(
                                                        childData: child,
                                                      ),
                                                ),
                                              );
                                            } else {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'بيانات الطفل غير مكتملة أو غير صالحة.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                AppColors.primaryBlueColor,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            textStyle: TextStyle(),
                                          ),
                                          child: Text(
                                            'عرض المجموعات',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: SizedBox(
                                        height: 40,
                                        child: ElevatedButton(
                                          onPressed: () {
                                            if (child.account?.id != null &&
                                                child.account!.id!.isNotEmpty &&
                                                child.account!.id! !=
                                                    'string') {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      ReportListScreen(
                                                        childId:
                                                            child.account!.id!,
                                                      ),
                                                ),
                                              );
                                            } else {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'بيانات الطفل غير مكتملة أو غير صالحة.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors
                                                .primaryBlueColor
                                                .withOpacity(0.85),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            textStyle: TextStyle(),
                                          ),
                                          child: Text(
                                            'عرض التقارير',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// --- Child Details Screen ---

class ChildDetailsScreen extends StatefulWidget {
  final ChildData childData;

  ChildDetailsScreen({required this.childData});

  @override
  _ChildDetailsScreenState createState() => _ChildDetailsScreenState();
}

class _ChildDetailsScreenState extends State<ChildDetailsScreen> {
  late Map<int?, String> _groupNamesMap;
  Map<int?, bool> _isGroupExpanded = {}; // Track expanded state for each group
  bool _isGroupActionLoading = false;
  int? _loadingGroupId;

  @override
  void initState() {
    super.initState();
    _groupNamesMap = {
      for (var group in widget.childData.groups) group.groupId: group.groupName,
    };
    // Initialize all groups as collapsed
    for (var group in widget.childData.groups) {
      _isGroupExpanded[group.groupId] = false;
    }
  }

  // Add function to call open-test-group endpoint
  Future<void> _openTestGroup(String childId, int? groupId) async {
    if (groupId == null) return;
    log('OpenTestGroup: Icon tapped for groupId: $groupId, childId: $childId');
    setState(() {
      _isGroupActionLoading = true;
      _loadingGroupId = groupId;
    });
    final token = await ApiService().getToken();
    if (token == null || token.isEmpty) {
      log('OpenTestGroup: No token found.');
      setState(() {
        _isGroupActionLoading = false;
        _loadingGroupId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('رمز المصادقة مفقود. يرجى تسجيل الدخول.')),
      );
      return;
    }
    try {
      if (groupId > 9) {
        // Step 1: open-type3session
        final type3Success = await ApiService().openType3Session(
          childId,
          token,
        );
        if (!type3Success) {
          throw Exception('فشل تهيئة بيانات اختبارات القسم 3.');
        }
        // Step 2: open-first-type3-test
        final result = await ApiService().openFirstType3Test(childId, token);
        if (result == null) {
          throw Exception('فشل الاتصال بالخادم.');
        }
        if (result['statusCode'] == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم فتح اختبار النوع الثالث بنجاح.')),
          );
        } else {
          // Show the error message from the response
          final Map<String, dynamic> body = jsonDecode(result['body']);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(body['message'] ?? 'فشل فتح اختبار النوع الثالث.'),
            ),
          );
        }
      } else {
        // The original logic for groupId <= 9
        final url = Uri.parse('$baseUrl/doctor/doctor/open-test-group');
        final response = await http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
            'accept': '*/*',
          },
          body: jsonEncode({'childId': childId, 'groupId': groupId}),
        );
        if (response.statusCode == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم فتح اختبار المجموعة بنجاح.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل فتح اختبار المجموعة: ${response.body}'),
            ),
          );
        }
      }
    } catch (e) {
      log('OpenTestGroup: Exception for groupId: $groupId, error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('حدث خطأ: $e')));
    } finally {
      setState(() {
        _isGroupActionLoading = false;
        _loadingGroupId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.childData.account;
    final String childName =
        (account?.name != null &&
            account!.name!.isNotEmpty &&
            account.name != 'string')
        ? account.name!
        : 'غير متاح';
    final String childSurname =
        (account?.surname != null &&
            account!.surname!.isNotEmpty &&
            account.surname != 'string')
        ? account.surname!
        : '';
    final String childEmail = account?.email ?? 'غير متاح';
    final String childBirthDate =
        account?.birthDate?.split('T')[0] ?? 'غير متاح';
    final String assessmentStatus = account?.hasCompletedAssessment == true
        ? 'مكتمل'
        : 'غير مكتمل';

    if (account == null ||
        account.id == null ||
        account.id!.isEmpty ||
        account.id! == 'string') {
      return Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          title: Text('بيانات الطفل'),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.primaryBlueColor,
        ),
        body: Center(
          child: Text(
            'لا يمكن عرض تفاصيل هذا الطفل. بيانات الحساب غير متوفرة أو غير مكتملة.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: Colors.red),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: null,
        title: Text(
          'بيانات الطفل',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryBlueColor,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.arrow_forward_ios, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'رجوع',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChildPlanScreen(
                          childId: account.id!,
                          groupNamesMap: _groupNamesMap,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    'تعديل الخطة العلاجية',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SizedBox(height: 24),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                margin: EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'اسم الطفل : $childName${childSurname.isNotEmpty ? ' $childSurname' : ''}',
                      style: TextStyle(fontSize: 20, color: Colors.black),
                      textAlign: TextAlign.right,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'البريد الإلكتروني : $childEmail',
                      style: TextStyle(fontSize: 18, color: Colors.black),
                      textAlign: TextAlign.right,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'تاريخ الميلاد : $childBirthDate',
                      style: TextStyle(fontSize: 18, color: Colors.black),
                      textAlign: TextAlign.right,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'حالة التقييم : $assessmentStatus',
                      style: TextStyle(fontSize: 18, color: Colors.black),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
              // Groups List
              ...widget.childData.groups.map((group) {
                final expanded = _isGroupExpanded[group.groupId] ?? false;
                return Container(
                  margin: const EdgeInsets.only(bottom: 18.0),
                  decoration: BoxDecoration(
                    color: Color(0xFFF9FBFD),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.07),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          setState(() {
                            _isGroupExpanded[group.groupId] = !expanded;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 24,
                            horizontal: 18,
                          ),
                          child: Row(
                            children: [
                              // Chevron icon (expand/collapse)
                              AnimatedRotation(
                                turns: expanded ? 0.5 : 0.0,
                                duration: Duration(milliseconds: 200),
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.primaryBlueColor,
                                  size: 32,
                                ),
                              ),
                              SizedBox(width: 12),
                              // Group name
                              Expanded(
                                child: Text(
                                  group.groupName,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryBlueColor,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              // Action icon (open test group)
                              SizedBox(width: 12),
                              _isGroupActionLoading &&
                                      _loadingGroupId == group.groupId
                                  ? SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              AppColors.primaryBlueColor,
                                            ),
                                      ),
                                    )
                                  : IconButton(
                                      icon: Icon(
                                        Icons.lock_open,
                                        color: AppColors.primaryBlueColor,
                                      ),
                                      tooltip: 'فتح اختبار المجموعة',
                                      onPressed: () => _openTestGroup(
                                        account!.id!,
                                        group.groupId,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ),
                      if (expanded)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                          child: Column(
                            children: group.sessions.map((session) {
                              return Container(
                                margin: EdgeInsets.only(bottom: 10),
                                padding: EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'العنوان: ${session.title}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimaryColor,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'الوصف: ${session.description}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textSecondaryColor,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'مكتمل: ${session.done == 1 ? 'نعم' : 'لا'}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: session.done == 1
                                            ? AppColors.greenColor
                                            : AppColors.orangeColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
              SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Child Plan Screen ---
class ChildPlanScreen extends StatefulWidget {
  final String childId;
  final Map<int?, String> groupNamesMap; // Receive group names map

  ChildPlanScreen({required this.childId, required this.groupNamesMap});

  @override
  _ChildPlanScreenState createState() => _ChildPlanScreenState();
}

class _ChildPlanScreenState extends State<ChildPlanScreen> {
  final ApiService _apiService = ApiService();
  ChildPlanResponse? _childPlan;
  List<AvailableSession>? _availableSessions; // Keep this for the Add dialog
  bool _isLoading = true;
  String? _errorMessage;
  // Removed Map<int?, bool> _isGroupExpanded as grouping is removed

  @override
  void initState() {
    super.initState();
    _fetchChildPlan();
    _fetchAvailableSessions(); // Fetch available sessions for the dialog
  }

  void _fetchChildPlan() async {
    log(
      'ChildPlanScreen: Attempting to fetch child plan for ID: ${widget.childId}',
    );
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      log('ChildPlanScreen: No token found, redirecting to login.');
      setState(() {
        _errorMessage = 'Authentication token not found. Please log in again.';
        _isLoading = false;
      });
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (context) => LoginScreen()));
      return;
    }

    try {
      final plan = await _apiService.fetchChildPlan(widget.childId, token);
      setState(() {
        _isLoading = false;
        if (plan != null) {
          _childPlan = plan;
          log(
            'ChildPlanScreen: Successfully loaded child plan with ${plan.sessions.length} sessions.',
          );
        } else {
          log('ChildPlanScreen: Failed to load child\'s plan, plan is null.');
          _errorMessage = 'فشل تحميل خطة الطفل.';
        }
      });
    } catch (e) {
      log(
        'ChildPlanScreen: Error fetching child\'s plan: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      setState(() {
        _isLoading = false;
        _errorMessage = 'خطأ في جلب خطة الطفل: $e';
      });
    }
  }

  void _fetchAvailableSessions() async {
    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      return;
    }

    log(
      'ChildPlanScreen: Attempting to fetch available sessions for childId: ${widget.childId}',
    );
    final availableSessions = await _apiService.fetchAvailableSessions(
      widget.childId,
      token,
    );

    setState(() {
      if (availableSessions != null) {
        _availableSessions = availableSessions;
        log(
          'ChildPlanScreen: Successfully loaded ${availableSessions.length} available sessions.',
        );
      } else {
        log('ChildPlanScreen: Failed to load available sessions.');
      }
    });
  }

  void _togglePrioritization(ChildPlanSession session) async {
    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      log('ChildPlanScreen: Prioritization failed, no authentication token.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Authentication token missing. Please log in.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      bool success;
      if (session.isPrioritized == true) {
        log(
          'ChildPlanScreen: Attempting to remove prioritization for session ID: ${session.sessionId}',
        );
        success = await _apiService.removePrioritization(
          widget.childId,
          session.sessionId,
          token,
        );
      } else {
        log(
          'ChildPlanScreen: Attempting to prioritize session ID: ${session.sessionId}',
        );
        success = await _apiService.prioritizeSession(
          widget.childId,
          session.sessionId,
          token,
        );
      }

      if (success) {
        log('ChildPlanScreen: Prioritization toggled successfully.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              session.isPrioritized == true
                  ? 'تم إزالة الأولوية بنجاح'
                  : 'تم تحديد الأولوية بنجاح',
            ),
            backgroundColor: AppColors.greenColor,
          ),
        );
        _fetchChildPlan();
      } else {
        log('ChildPlanScreen: Prioritization toggle failed.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل تحديث الأولوية'),
            backgroundColor: AppColors.redColor,
          ),
        );
      }
    } catch (e) {
      log(
        'ChildPlanScreen: Error during prioritization toggle: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: ${e.toString()}'),
          backgroundColor: AppColors.redColor,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _removeSession(int sessionId) async {
    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      log('ChildPlanScreen: Remove session failed, no authentication token.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Authentication token missing. Please log in.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      log('ChildPlanScreen: Attempting to remove session ID: ${sessionId}');
      bool success = await _apiService.removeSessionFromChildPlan(
        widget.childId,
        sessionId,
        token,
      );

      if (success) {
        log('ChildPlanScreen: Session removed successfully.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تمت إزالة الجلسة بنجاح.'),
            backgroundColor: AppColors.greenColor,
          ),
        );
        _fetchChildPlan();
        _fetchAvailableSessions();
      } else {
        log('ChildPlanScreen: Session removal failed.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل إزالة الجلسة.'),
            backgroundColor: AppColors.redColor,
          ),
        );
      }
    } catch (e) {
      log(
        'ChildPlanScreen: Error during session removal: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: ${e.toString()}'),
          backgroundColor: AppColors.redColor,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _updateSessionDoneStatus(ChildPlanSession session, bool done) async {
    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      log('ChildPlanScreen: Update status failed, no authentication token.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Authentication token missing. Please log in.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      log(
        'ChildPlanScreen: Attempting to update session ID: ${session.sessionId} to done: $done',
      );
      bool success = await _apiService.updateSessionStatus(
        widget.childId,
        session.sessionId,
        done,
        token,
      );

      if (success) {
        log('ChildPlanScreen: Session status updated successfully.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              done
                  ? 'تم تحديد الجلسة كمكتملة.'
                  : 'تم تحديد الجلسة كغير مكتملة.',
            ),
            backgroundColor: AppColors.greenColor,
          ),
        );
        _fetchChildPlan();
      } else {
        log('ChildPlanScreen: Session status update failed.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل تحديث حالة الجلسة.'),
            backgroundColor: AppColors.redColor,
          ),
        );
      }
    } catch (e) {
      log(
        'ChildPlanScreen: Error during session status update: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: ${e.toString()}'),
          backgroundColor: AppColors.redColor,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showAvailableSessionsDialog() async {
    // Re-fetch available sessions right before showing dialog to ensure freshness
    _fetchAvailableSessions();

    if (_availableSessions == null || _availableSessions!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('لا توجد جلسات متاحة للإضافة'),
          backgroundColor: AppColors.orangeColor,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        // Use dialogContext to avoid confusion with main context
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'إضافة جلسة جديدة',
            style: TextStyle(
              color: AppColors.primaryBlueColor,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          content: Container(
            width: double.maxFinite,
            height:
                MediaQuery.of(dialogContext).size.height *
                0.6, // Constrain height for dialog
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _availableSessions!.length,
              itemBuilder: (context, index) {
                final session = _availableSessions![index];
                return Container(
                  margin: EdgeInsets.only(bottom: 8),
                  child: ElevatedButton(
                    onPressed: () async {
                      // Call add session from dialog context
                      final token = await _apiService.getToken();
                      if (token == null || token.isEmpty) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Authentication token missing. Please log in.',
                            ),
                          ),
                        );
                        return;
                      }
                      try {
                        bool success = await _apiService.addSessionToChildPlan(
                          widget.childId,
                          session.sessionId,
                          token,
                        );
                        if (success) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text('تمت إضافة الجلسة بنجاح.'),
                              backgroundColor: AppColors.greenColor,
                            ),
                          );
                          Navigator.of(dialogContext).pop(
                            true,
                          ); // Pop dialog with true to trigger refresh
                        } else {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: Text('فشل إضافة الجلسة.'),
                              backgroundColor: AppColors.redColor,
                            ),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text('خطأ: ${e.toString()}'),
                            backgroundColor: AppColors.redColor,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      session.sessionName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(
                dialogContext,
              ).pop(false), // Pop dialog with false
              child: Text(
                'إلغاء',
                style: TextStyle(color: AppColors.textSecondaryColor),
              ),
            ),
          ],
        );
      },
    ).then((result) {
      // This is executed after the dialog is dismissed
      if (result == true) {
        log(
          'ChildPlanScreen: Add Session Dialog returned true, refreshing plan and available sessions.',
        );
        _fetchChildPlan();
        _fetchAvailableSessions();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    log('ChildPlanScreen: Building UI for child plan.');
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: Text(
          'الخطة العلاجية للطفل', // Title only in AppBar
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryBlueColor,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.primaryBlueColor,
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryBlueColor,
                ),
              ),
            )
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red, fontSize: 18),
                ),
              ),
            )
          : _childPlan == null || _childPlan!.sessions.isEmpty
          ? Center(
              child: Text(
                'لا توجد جلسات في الخطة العلاجية لهذا الطفل.',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondaryColor,
                ),
                textAlign: TextAlign.center,
              ),
            )
          : ListView.builder(
              // Changed to ListView.builder for direct session listing
              padding: const EdgeInsets.all(20.0),
              itemCount: _childPlan!.sessions.length, // Direct sessions count
              itemBuilder: (context, index) {
                final session = _childPlan!.sessions[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16.0),
                  decoration: BoxDecoration(
                    color: AppColors.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                // Prioritize / Remove Prioritization button
                                IconButton(
                                  onPressed: () =>
                                      _togglePrioritization(session),
                                  icon: Icon(
                                    session.isPrioritized == true
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: session.isPrioritized == true
                                        ? AppColors.amberColor
                                        : AppColors.textSecondaryColor,
                                  ),
                                ),
                                // Remove Session button
                                IconButton(
                                  onPressed: () =>
                                      _removeSession(session.sessionId),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: AppColors.redColor,
                                  ),
                                ),
                                // Combined Done/Not Done toggle button
                                IconButton(
                                  onPressed: () => _updateSessionDoneStatus(
                                    session,
                                    session.done == 0,
                                  ), // Toggle done status
                                  icon: Icon(
                                    session.done == 1
                                        ? Icons.check_circle
                                        : Icons.check_circle_outline,
                                    color: session.done == 1
                                        ? AppColors.greenColor
                                        : AppColors.textSecondaryColor,
                                  ),
                                ),
                              ],
                            ),
                            Expanded(
                              child: Text(
                                session.title,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimaryColor,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          session.description,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondaryColor,
                          ),
                          textAlign: TextAlign.right,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'الحالة: ${session.done == 1 ? 'مكتمل' : 'غير مكتمل'}',
                          style: TextStyle(
                            fontSize: 14,
                            color: session.done == 1
                                ? AppColors.greenColor
                                : AppColors.orangeColor,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.right,
                        ),
                        // Removed doctorNote check here as per request
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAvailableSessionsDialog,
        label: Text('إضافة جلسة جديدة', style: TextStyle(color: Colors.white)),
        icon: Icon(Icons.add, color: Colors.white),
        backgroundColor: AppColors.primaryBlueColor,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

// --- New Add Session Screen (as a Dialog) ---
// This class is used within showDialog, it's not a separate route.
class AddSessionScreen extends StatefulWidget {
  final String childId;

  AddSessionScreen({required this.childId});

  @override
  _AddSessionScreenState createState() => _AddSessionScreenState();
}

class _AddSessionScreenState extends State<AddSessionScreen> {
  final ApiService _apiService = ApiService();
  List<AvailableSession>? _availableSessions;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchAvailableSessions();
  }

  void _fetchAvailableSessions() async {
    log(
      'AddSessionScreen (Dialog): Attempting to fetch available sessions for child ID: ${widget.childId}',
    );
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      log(
        'AddSessionScreen (Dialog): No token found. Cannot fetch available sessions.',
      );
      setState(() {
        _isLoading = false;
        _errorMessage = 'جلساتك انتهت. يرجى تسجيل الدخول مرة أخرى.';
      });
      return;
    }

    try {
      final sessions = await _apiService.fetchAvailableSessions(
        widget.childId,
        token,
      );
      setState(() {
        _isLoading = false;
        if (sessions != null) {
          _availableSessions = sessions;
          log(
            'AddSessionScreen (Dialog): Successfully loaded ${sessions.length} available sessions.',
          );
        } else {
          log(
            'AddSessionScreen (Dialog): Failed to load available sessions, sessions is null.',
          );
          _errorMessage = 'فشل تحميل الجلسات المتاحة.';
        }
      });
    } catch (e) {
      log(
        'AddSessionScreen (Dialog): Error fetching available sessions: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      setState(() {
        _isLoading = false;
        _errorMessage = 'خطأ: $e';
      });
    }
  }

  void _handleAddSession(AvailableSession session) async {
    final token = await _apiService.getToken();
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('رمز المصادقة مفقود. يرجى تسجيل الدخول.'),
          backgroundColor: AppColors.redColor,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      log(
        'AddSessionScreen (Dialog): Attempting to add session ID: ${session.sessionId} to child plan.',
      );
      bool success = await _apiService.addSessionToChildPlan(
        widget.childId,
        session.sessionId,
        token,
      );

      if (success) {
        log('AddSessionScreen (Dialog): Session added successfully.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تمت إضافة الجلسة بنجاح.'),
            backgroundColor: AppColors.greenColor,
          ),
        );
        Navigator.of(
          context,
        ).pop(true); // Pop dialog with true to trigger refresh
      } else {
        log('AddSessionScreen (Dialog): Session addition failed.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل إضافة الجلسة.'),
            backgroundColor: AppColors.redColor,
          ),
        );
      }
    } catch (e) {
      log(
        'AddSessionScreen (Dialog): Error adding session: $e',
        error: e,
        stackTrace: StackTrace.current,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: ${e.toString()}'),
          backgroundColor: AppColors.redColor,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    log('AddSessionScreen (Dialog): Building UI.');
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'إضافة جلسة جديدة',
        style: TextStyle(
          color: AppColors.primaryBlueColor,
          fontWeight: FontWeight.bold,
        ),
        textAlign: TextAlign.center,
      ),
      content: _isLoading
          ? Container(
              height: 100, // Fixed height for loading state
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.primaryBlueColor,
                  ),
                ),
              ),
            )
          : _errorMessage != null
          ? Container(
              height: 100, // Fixed height for error state
              child: Center(
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red, fontSize: 16),
                ),
              ),
            )
          : (_availableSessions == null || _availableSessions!.isEmpty)
          ? Container(
              height: 100, // Fixed height for no sessions state
              child: Center(
                child: Text(
                  'لا توجد جلسات متاحة للإضافة.',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondaryColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Container(
              width: double.maxFinite,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ), // Constrain height for dialog
              child: ListView.builder(
                shrinkWrap: true, // Important for ListView inside Dialog
                itemCount: _availableSessions!.length,
                itemBuilder: (context, index) {
                  final session = _availableSessions![index];
                  return Container(
                    margin: EdgeInsets.only(bottom: 8),
                    child: ElevatedButton(
                      onPressed: () => _handleAddSession(session),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        session.sessionName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(false), // Pop dialog with false
          child: Text(
            'إلغاء',
            style: TextStyle(color: AppColors.textSecondaryColor),
          ),
        ),
      ],
    );
  }
}

// --- Splash Screen ---
class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _checkTokenAndNavigate();
  }

  void _checkTokenAndNavigate() async {
    final token = await _apiService.getToken();
    await Future.delayed(Duration(seconds: 2));
    if (token != null && token.isNotEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => ChildrenListScreen()),
      );
    } else {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (context) => LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: Center(
        child: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            color: AppColors.primaryBlueColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(70),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Image.asset('assets/img/logo.png', fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}

// --- Doctor Info Model ---
class DoctorInfo {
  final String docName;
  final String degree;
  final String about;
  final String email;

  DoctorInfo({
    required this.docName,
    required this.degree,
    required this.about,
    required this.email,
  });

  factory DoctorInfo.fromJson(Map<String, dynamic> json) {
    return DoctorInfo(
      docName: json['doc_Name'] ?? '',
      degree: json['degree'] ?? '',
      about: json['about'] ?? '',
      email: json['email'] ?? '',
    );
  }
}

// --- Edit Profile Screen ---
class EditProfileScreen extends StatefulWidget {
  final String authToken;
  EditProfileScreen({required this.authToken});

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();
  TextEditingController _nameController = TextEditingController();
  TextEditingController _degreeController = TextEditingController();
  TextEditingController _aboutController = TextEditingController();
  String _email = '';
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;
  DoctorInfo? _originalInfo;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  void _fetchProfile() async {
    setState(() {
      _isLoading = true;
    });
    final info = await _apiService.fetchDoctorInfo(widget.authToken);
    if (info != null) {
      setState(() {
        _originalInfo = info;
        _nameController.text = info.docName;
        _degreeController.text = info.degree;
        _aboutController.text = info.about;
        _email = info.email;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'فشل تحميل بيانات الملف الشخصي';
        _isLoading = false;
      });
    }
  }

  void _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _successMessage = null;
    });
    final docName = _nameController.text.trim().isEmpty
        ? _originalInfo?.docName ?? ''
        : _nameController.text.trim();
    final degree = _degreeController.text.trim().isEmpty
        ? _originalInfo?.degree ?? ''
        : _degreeController.text.trim();
    final about = _aboutController.text.trim().isEmpty
        ? _originalInfo?.about ?? ''
        : _aboutController.text.trim();
    final url = Uri.parse('$baseUrl/doctor/update-doctor-info');
    final headers = {
      'accept': '*/*',
      'Authorization': 'Bearer ${widget.authToken}',
      'Content-Type': 'application/json',
    };
    final body = jsonEncode({
      'doc_Name': docName,
      'degree': degree,
      'about': about,
    });
    try {
      final response = await http.put(url, headers: headers, body: body);
      if (response.statusCode == 200) {
        setState(() {
          _successMessage = 'تم تحديث الملف الشخصي بنجاح';
        });
      } else {
        setState(() {
          _errorMessage = 'فشل تحديث الملف الشخصي: ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'حدث خطأ أثناء التحديث: $e';
      });
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  void _handleLogout() async {
    await _apiService.clearToken();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تعديل الملف الشخصي',
          style: TextStyle(color: AppColors.primaryBlueColor),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.primaryBlueColor),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    if (_successMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Text(
                          _successMessage!,
                          style: TextStyle(color: Colors.green),
                        ),
                      ),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(labelText: 'اسم الطبيب'),
                      validator: (value) => value == null || value.isEmpty
                          ? 'الرجاء إدخال اسم الطبيب'
                          : null,
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _degreeController,
                      decoration: InputDecoration(labelText: 'الدرجة العلمية'),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      controller: _aboutController,
                      decoration: InputDecoration(labelText: 'عن الطبيب'),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      initialValue: _email,
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني',
                      ),
                      enabled: false,
                    ),
                    Spacer(),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSaving
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'حفظ التغييرات',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _handleLogout,
                      icon: Icon(Icons.logout, color: AppColors.redColor),
                      label: Text(
                        'تسجيل الخروج',
                        style: TextStyle(color: AppColors.redColor),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.redColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
