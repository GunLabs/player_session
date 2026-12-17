import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/airplay/local_airplay_http_server.dart';

void main() {
  group('LocalAirPlayHttpServer.isPrivateIp', () {
    test('accepts RFC1918 ranges', () {
      expect(LocalAirPlayHttpServer.isPrivateIp('10.0.0.1'), isTrue);
      expect(LocalAirPlayHttpServer.isPrivateIp('172.16.0.1'), isTrue);
      expect(LocalAirPlayHttpServer.isPrivateIp('172.31.255.1'), isTrue);
      expect(LocalAirPlayHttpServer.isPrivateIp('192.168.1.1'), isTrue);
    });

    test('rejects public and invalid', () {
      expect(LocalAirPlayHttpServer.isPrivateIp('8.8.8.8'), isFalse);
      expect(LocalAirPlayHttpServer.isPrivateIp('172.15.0.1'), isFalse);
      expect(LocalAirPlayHttpServer.isPrivateIp('172.32.0.1'), isFalse);
      expect(LocalAirPlayHttpServer.isPrivateIp('127.0.0.1'), isFalse);
      expect(LocalAirPlayHttpServer.isPrivateIp('bad'), isFalse);
    });
  });
}
