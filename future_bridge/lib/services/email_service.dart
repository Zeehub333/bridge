import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailService {
  // START: Email Configuration
  // You need a Gmail App Password for this to work securely.
  // 1. Go to https://myaccount.google.com/security
  // 2. Enable 2-Step Verification
  // 3. Search for "App Passwords"
  // 4. Create one for "Mail" and use it below.
  static const String _username = 'zeeinyemen@gmail.com'; // REPLACE WITH YOUR EMAIL
  static const String _password = 'sexe gxxh qhug tvoi';    // REPLACE WITH YOUR APPLICATION SPECIFIC PASSWORD
  // END: Email Configuration

  Future<bool> sendVerificationCode(String email, String code) async {
    // If credentials are not set, we simulate success and print the code
    if (_username.contains('your-email') || _password.contains('your-app-password')) {
      print('--- MOCK EMAIL ---');
      print('To: $email');
      print('Subject: FutureBridge Verification Code');
      print('Code: $code');
      print('------------------');
      return true;
    }

    final smtpServer = gmail(_username, _password);

    final message = Message()
      ..from = Address(_username, 'FutureBridge Team')
      ..recipients.add(email)
      ..subject = 'رمز التحقق الخاص بك - FutureBridge'
      ..text = 'رمز التحقق الخاص بك هو: $code\n\nصالح لمدة 10 دقائق.'
      ..html = '''
        <div style="direction: rtl; font-family: Arial, sans-serif;">
          <h2>مرحباً بك في جسر المستقبل</h2>
          <p>لاستكمال تسجيل حسابك، يرجى استخدام رمز التحقق التالي:</p>
          <h1 style="color: #4A90E2; letter-spacing: 5px;">$code</h1>
          <p>هذا الرمز صالح لمدة 10 دقائق.</p>
          <hr>
          <p style="font-size: 12px; color: gray;">إذا لم تطلب هذا الرمز، يرجى تجاهل هذه الرسالة.</p>
        </div>
      ''';

    try {
      final sendReport = await send(message, smtpServer);
      print('Message sent: ${sendReport.toString()}');
      return true;
    } catch (e) {
      print('Message not sent. Error: $e');
      return false;
    }
  }

  Future<bool> sendApprovalEmail(String recipientEmail, String name) async {
    // If credentials are placeholder, use mock
    if (_username.contains('your-email')) {
      print('--- MOCK EMAIL ---');
      print('To: $recipientEmail');
      print('Subject: Approval Notification');
      print('Body: Congratulations $name! Your account has been approved by your college.');
      print('------------------');
      return true;
    }

    final smtpServer = gmail(_username, _password);

    final message = Message()
      ..from = Address(_username, 'Future Bridge App')
      ..recipients.add(recipientEmail)
      ..subject = 'تمت الموافقة على حسابك - Future Bridge'
      ..text = 'مرحباً $name،\n\nيسرنا إخبارك بأنه تمت الموافقة على حسابك من قبل كليتك. يمكنك الآن استكشاف جميع ميزات التطبيق.\n\nمع تحيات فريق Future Bridge';

    try {
      final sendReport = await send(message, smtpServer);
      print('Message sent: ' + sendReport.toString());
      return true;
    } catch (e) {
      print('Message not sent. \n' + e.toString());
      return false;
    }
  }
}
