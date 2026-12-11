<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

namespace OCA\DecoderSecureBark\Service;

use OCP\Http\Client\IClientService;
use RuntimeException;

class BarkDelivery {
	private const ENDPOINT = 'https://api.day.app/push';

	public function __construct(private IClientService $clients) {
	}

	public static function isDeviceKey(#[\SensitiveParameter] string $key): bool {
		return preg_match('/\A[A-Za-z0-9]{8,128}\z/', $key) === 1;
	}

	public function send(#[\SensitiveParameter] string $key, string $alert): void {
		if (!self::isDeviceKey($key)) {
			throw new RuntimeException('Invalid Bark device key');
		}

		$response = $this->clients->newClient()->post(self::ENDPOINT, [
			'connect_timeout' => 1,
			'timeout' => 2,
			'allow_redirects' => false,
			'json' => [
				'device_key' => $key,
				'title' => 'DecoderSecure',
				'body' => $alert,
				'group' => 'DecoderSecure',
			],
		]);

		$body = json_decode($response->getBody(), true, flags: JSON_THROW_ON_ERROR);
		if ($response->getStatusCode() !== 200 || ($body['code'] ?? null) !== 200) {
			throw new RuntimeException('Bark did not accept the notification');
		}
	}
}
