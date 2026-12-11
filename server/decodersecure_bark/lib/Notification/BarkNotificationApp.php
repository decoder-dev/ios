<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

namespace OCA\DecoderSecureBark\Notification;

use OCA\DecoderSecureBark\Service\BarkDelivery;
use OCA\DecoderSecureBark\Service\BarkSubscriptions;
use OCP\IConfig;
use OCP\Notification\IDeferrableApp;
use OCP\Notification\INotification;
use Psr\Log\LoggerInterface;

class BarkNotificationApp implements IDeferrableApp {
	private bool $deferring = false;
	/** @var list<array{string, bool}> */
	private array $pending = [];

	public function __construct(
		private BarkSubscriptions $subscriptions,
		private BarkDelivery $delivery,
		private IConfig $config,
		private LoggerInterface $logger,
	) {
	}

	public function notify(INotification $notification): void {
		if ($notification->getApp() !== 'spreed') {
			return;
		}

		$subject = $notification->getSubject();
		$isCall = $notification->getObjectType() === 'call' && $subject === 'call';
		$isMessage = $notification->getObjectType() === 'chat'
			&& in_array($subject, ['chat', 'reply', 'mention', 'mention_direct', 'mention_all', 'mention_group', 'mention_team'], true);
		if (!$isCall && !$isMessage) {
			return;
		}

		$userId = $notification->getUser();
		if ($this->deferring) {
			$this->pending[] = [$userId, $isCall];
			return;
		}
		$this->deliver($userId, $isCall);
	}

	public function defer(): void {
		$this->deferring = true;
	}

	public function flush(): void {
		$pending = $this->pending;
		$this->pending = [];
		$this->deferring = false;
		foreach ($pending as [$userId, $isCall]) {
			$this->deliver($userId, $isCall);
		}
	}

	private function deliver(string $userId, bool $isCall): void {
		try {
			$key = $this->subscriptions->getKey($userId);
			if ($key === null) {
				return;
			}

			$lang = $this->config->getUserValue($userId, 'core', 'lang', 'en');
			$isRussian = substr($lang, 0, 2) === 'ru';
			if ($isCall) {
				$alert = $isRussian ? 'Входящий звонок' : 'Incoming call';
			} else {
				$alert = $isRussian ? 'Новое сообщение' : 'New message';
			}
			$this->delivery->send($key, $alert);
		} catch (\Throwable) {
			// This observer must never interrupt Talk. HTTP exceptions can contain the Bark key.
			$this->logger->warning('Bark delivery failed. Use occ decodersecure:bark test to check the subscription.', [
				'app' => 'decodersecure_bark',
			]);
		}
	}

	public function markProcessed(INotification $notification): void {
		// The Nextcloud notification manager doesn't recall alerts already handed to Bark.
	}

	public function getCount(INotification $notification): int {
		// The regular Nextcloud Notifications app owns and counts notifications.
		return 0;
	}
}
