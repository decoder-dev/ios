<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

namespace OCA\DecoderSecureBark\Controller;

use OCA\DecoderSecureBark\AppInfo\Application;
use OCA\DecoderSecureBark\Service\BarkDelivery;
use OCA\DecoderSecureBark\Service\BarkSubscriptions;
use OCP\AppFramework\Controller;
use OCP\AppFramework\Http;
use OCP\AppFramework\Http\Attribute\NoAdminRequired;
use OCP\AppFramework\Http\Attribute\NoCSRFRequired;
use OCP\AppFramework\Http\Attribute\UserRateLimit;
use OCP\AppFramework\Http\DataResponse;
use OCP\AppFramework\Http\TemplateResponse;
use OCP\IRequest;
use OCP\IUserSession;
use OCP\Util;

class PairingController extends Controller {
	public function __construct(
		IRequest $request,
		private IUserSession $users,
		private BarkSubscriptions $subscriptions,
		private BarkDelivery $delivery,
	) {
		parent::__construct(Application::APP_ID, $request);
	}

	#[NoAdminRequired]
	#[NoCSRFRequired]
	public function page(): TemplateResponse {
		$user = $this->users->getUser();
		Util::addScript(Application::APP_ID, 'pairing');
		return new TemplateResponse(Application::APP_ID, 'pair', [
			'enabled' => $user !== null && $this->subscriptions->isEnabled($user->getUID()),
		]);
	}

	#[NoAdminRequired]
	#[UserRateLimit(limit: 5, period: 60)]
	public function enable(#[\SensitiveParameter] string $key = ''): DataResponse {
		$user = $this->users->getUser();
		if ($user === null) {
			return $this->failure('Войди в Nextcloud.', Http::STATUS_UNAUTHORIZED);
		}
		$key = trim($key);
		if (!BarkDelivery::isDeviceKey($key)) {
			return $this->failure('Вставь ключ устройства из Bark.', Http::STATUS_BAD_REQUEST);
		}

		try {
			$this->delivery->send($key, 'Тестовое уведомление DecoderSecure');
			$this->subscriptions->enable($user->getUID(), $key);
			return new DataResponse(['enabled' => true, 'message' => 'Bark принял тестовый пуш. Проверь iPhone.']);
		} catch (\Throwable) {
			return $this->failure('Не удалось подключить Bark. Проверь ключ устройства и повтори попытку.', Http::STATUS_BAD_GATEWAY);
		}
	}

	#[NoAdminRequired]
	#[UserRateLimit(limit: 5, period: 60)]
	public function test(): DataResponse {
		$user = $this->users->getUser();
		if ($user === null) {
			return $this->failure('Войди в Nextcloud.', Http::STATUS_UNAUTHORIZED);
		}

		try {
			$key = $this->subscriptions->getKey($user->getUID());
			if ($key === null) {
				return $this->failure('Сначала подключи Bark.', Http::STATUS_BAD_REQUEST);
			}
			$this->delivery->send($key, 'Тестовое уведомление DecoderSecure');
			return new DataResponse(['enabled' => true, 'message' => 'Bark принял тестовый пуш. Проверь iPhone.']);
		} catch (\Throwable) {
			return $this->failure('Не удалось отправить тест в Bark.', Http::STATUS_BAD_GATEWAY);
		}
	}

	#[NoAdminRequired]
	public function disable(): DataResponse {
		$user = $this->users->getUser();
		if ($user === null) {
			return $this->failure('Войди в Nextcloud.', Http::STATUS_UNAUTHORIZED);
		}
		$this->subscriptions->disable($user->getUID());
		return new DataResponse(['enabled' => false, 'message' => 'Уведомления через Bark отключены.']);
	}

	private function failure(string $message, int $status): DataResponse {
		return new DataResponse(['message' => $message], $status);
	}
}
