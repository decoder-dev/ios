<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

namespace OCA\DecoderSecureBark\Service;

use OCA\DecoderSecureBark\AppInfo\Application;
use OCP\IConfig;
use OCP\Security\ICrypto;

class BarkSubscriptions {
	private const CONFIG_KEY = 'device_key';

	public function __construct(
		private IConfig $config,
		private ICrypto $crypto,
	) {
	}

	public function isEnabled(string $userId): bool {
		return $this->config->getUserValue($userId, Application::APP_ID, self::CONFIG_KEY) !== '';
	}

	public function getKey(string $userId): ?string {
		$encrypted = $this->config->getUserValue($userId, Application::APP_ID, self::CONFIG_KEY);
		return $encrypted === '' ? null : $this->crypto->decrypt($encrypted);
	}

	public function enable(string $userId, #[\SensitiveParameter] string $key): void {
		$this->config->setUserValue($userId, Application::APP_ID, self::CONFIG_KEY, $this->crypto->encrypt($key));
	}

	public function disable(string $userId): void {
		$this->config->deleteUserValue($userId, Application::APP_ID, self::CONFIG_KEY);
	}
}
