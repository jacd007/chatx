@TestOn('vm')
library;

import 'dart:io';

import 'package:chatx/src/link_preview/fetcher_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool refused(String address) =>
      isPrivateAddressForTest(InternetAddress(address));

  test('refuses private and special IPv4 ranges', () {
    for (final address in [
      '127.0.0.1',
      '10.1.2.3',
      '172.16.0.1',
      '192.168.1.1',
      '169.254.169.254',
      '100.64.0.1',
      '0.0.0.0',
      '192.0.0.8',
      '192.0.2.1',
      '198.18.0.1',
      '198.19.255.254',
      '198.51.100.7',
      '203.0.113.9',
      '224.0.0.1',
      '255.255.255.255',
    ]) {
      expect(refused(address), isTrue, reason: address);
    }
  });

  test('refuses IPv6 forms that reach private IPv4 addresses', () {
    for (final address in [
      '::1',
      '::',
      'fe80::1',
      'fec0::1',
      'fd00::1',
      '::ffff:127.0.0.1',
      '::127.0.0.1', // IPv4-compatible
      '::10.0.0.1',
      '64:ff9b::7f00:1', // NAT64 of 127.0.0.1
      '64:ff9b::a9fe:a9fe', // NAT64 of 169.254.169.254
      '64:ff9b:1::1', // local-use NAT64
      '2002:7f00:1::', // 6to4 of 127.0.0.1
      '2002:c0a8:101::1', // 6to4 of 192.168.1.1
      '2001:0:4136:e378:8000:63bf:3fff:fdd2', // Teredo
    ]) {
      expect(refused(address), isTrue, reason: address);
    }
  });

  test('allows public addresses', () {
    for (final address in [
      '8.8.8.8',
      '93.184.216.34',
      '198.20.0.1',
      '2606:4700:4700::1111',
      '64:ff9b::808:808', // NAT64 of 8.8.8.8
      '2002:808:808::1', // 6to4 of 8.8.8.8
    ]) {
      expect(refused(address), isFalse, reason: address);
    }
  });
}
