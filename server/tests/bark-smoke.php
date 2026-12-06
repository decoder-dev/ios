<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

// Small interface doubles for running the delivery checks without a Nextcloud installation.
namespace OCP {
	interface IConfig {
		public function getUserValue($userId, $appName, $key, $default = '');
	}
}

namespace OCP\Security {
	interface ICrypto {
		public function decrypt(string $ciphertext): string;
	}
}

namespace OCP\Http\Client {
	interface IClientService {
		public function newClient();
	}
}

namespace OCP\Notification {
	interface INotification {
		public function getApp(): string;
		public function getSubject(): string;
		public function getObjectType(): string;
		public function getUser(): string;
	}

	interface IDeferrableApp {
		public function notify(INotification $notification): void;
		public function defer(): void;
		public function flush(): void;
		public function markProcessed(INotification $notification): void;
		public function getCount(INotification $notification): int;
	}
}

namespace Psr\Log {
	interface LoggerInterface {
		public function warning(string $message, array $context): void;
	}
}

namespace OCA\DecoderSecureBark\AppInfo {
	class Application {
		public const APP_ID = 'decodersecure_bark';
	}
}

namespace {
	use OCA\DecoderSecureBark\Notification\BarkNotificationApp;
	use OCA\DecoderSecureBark\Service\BarkDelivery;
	use OCA\DecoderSecureBark\Service\BarkSubscriptions;
	use OCP\Notification\INotification;

	require __DIR__ . '/../decodersecure_bark/lib/Service/BarkDelivery.php';
	require __DIR__ . '/../decodersecure_bark/lib/Service/BarkSubscriptions.php';
	require __DIR__ . '/../decodersecure_bark/lib/Notification/BarkNotificationApp.php';

	function check(bool $condition, string $message): void {
		if (!$condition) {
			throw new RuntimeException($message);
		}
	}

	function notification(string $app, string $type, string $subject, string $user = 'opted-in'): INotification {
		return new class ($app, $type, $subject, $user) implements INotification {
			public function __construct(private string $app, private string $type, private string $subject, private string $user) {
			}
			public function getApp(): string {
				return $this->app;
			}
			public function getSubject(): string {
				return $this->subject;
			}
			public function getObjectType(): string {
				return $this->type;
			}
			public function getUser(): string {
				return $this->user;
			}
			public function getMessage(): string {
				throw new RuntimeException('Never read private chat content');
			}
		};
	}

	$config = new class () implements \OCP\IConfig {
		public function getUserValue($userId, $appName, $key, $default = '') {
			return $userId === 'opted-in' ? ($key === 'lang' ? 'ru' : 'encrypted') : $default;
		}
	};
	$crypto = new class () implements \OCP\Security\ICrypto {
		public function decrypt(string $ciphertext): string {
			check($ciphertext === 'encrypted', 'Expected the encrypted value from config');
			return 'FakeDeviceKey123';
		}
	};
	$logger = new class () implements \Psr\Log\LoggerInterface {
		public array $warnings = [];
		public function warning(string $message, array $context): void {
			$this->warnings[] = [$message, $context];
		}
	};
	$http = new class () implements \OCP\Http\Client\IClientService {
		public array $sent = [];
		public bool $error = false;
		public function newClient() {
			return $this;
		}
		public function post(string $url, array $options) {
			check($url === 'https://api.day.app/push', 'Unexpected Bark destination');
			check($options['allow_redirects'] === false, 'Request must not forward the key to a redirect');
			$this->sent[] = $options['json'];
			if ($this->error) {
				throw new RuntimeException('Transport error with device key FakeDeviceKey123');
			}
			return new class () {
				public function getBody(): string {
					return '{"code":200}';
				}
				public function getStatusCode(): int {
					return 200;
				}
			};
		}
	};
	$observer = new BarkNotificationApp(new BarkSubscriptions($config, $crypto), new BarkDelivery($http), $config, $logger);
	$observer->notify(notification('files_sharing', 'chat', 'chat'));
	$observer->notify(notification('spreed', 'chat', 'reaction'));
	$observer->notify(notification('spreed', 'chat', 'chat', 'no-device'));
	check($http->sent === [], 'Unrelated events and users without a device must be ignored');

	$observer->defer();
	$observer->notify(notification('spreed', 'chat', 'mention_direct'));
	$observer->notify(notification('spreed', 'call', 'call'));
	check($http->sent === [], 'Delivery must wait until the caller flushes');
	$observer->flush();
	$observer->flush();
	check(array_column($http->sent, 'body') === ['Новое сообщение', 'Входящий звонок'], 'Expected one generic alert per event');
	check(array_keys($http->sent[0]) === ['device_key', 'title', 'body', 'group'], 'No chat metadata may leave the server');
	check($logger->warnings === [], 'Expected successful delivery');

	$http->error = true;
	$observer->notify(notification('spreed', 'chat', 'reply'));
	check(count($logger->warnings) === 1, 'Transport failure must be logged without failing Talk');
	check(!str_contains(json_encode($logger->warnings), 'FakeDeviceKey123'), 'Logs must not include the Bark device key');
	echo "Bark smoke checks passed.\n";
}
