<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

namespace OCA\DecoderSecureBark\Command;

use OCA\DecoderSecureBark\Service\BarkDelivery;
use OCA\DecoderSecureBark\Service\BarkSubscriptions;
use OCP\IUserManager;
use Symfony\Component\Console\Command\Command;
use Symfony\Component\Console\Input\InputArgument;
use Symfony\Component\Console\Input\InputInterface;
use Symfony\Component\Console\Output\OutputInterface;
use Symfony\Component\Console\Question\Question;

class BarkCommand extends Command {
	public function __construct(
		private IUserManager $users,
		private BarkSubscriptions $subscriptions,
		private BarkDelivery $delivery,
	) {
		parent::__construct();
	}

	protected function configure(): void {
		$this->setName('decodersecure:bark')
			->setDescription('Manage Bark alerts for a Nextcloud user')
			->addArgument('action', InputArgument::REQUIRED, 'enable, disable, status or test')
			->addArgument('user', InputArgument::REQUIRED, 'Nextcloud user ID');
	}

	protected function execute(InputInterface $input, OutputInterface $output): int {
		$userId = (string)$input->getArgument('user');
		$action = $input->getArgument('action');
		if (!$this->users->userExists($userId)) {
			$output->writeln('<error>Nextcloud user not found.</error>');
			return self::FAILURE;
		}

		try {
			switch ($action) {
				case 'enable':
					return $this->enable($input, $output, $userId);
				case 'disable':
					$this->subscriptions->disable($userId);
					$output->writeln('Bark alerts disabled.');
					return self::SUCCESS;
				case 'status':
					$output->writeln($this->subscriptions->isEnabled($userId) ? 'Bark alerts enabled.' : 'Bark alerts disabled.');
					return self::SUCCESS;
				case 'test':
					$key = $this->subscriptions->getKey($userId);
					if ($key === null) {
						$output->writeln('<error>No Bark device registered for this user.</error>');
						return self::FAILURE;
					}
					$this->delivery->send($key, 'DecoderSecure test notification');
					$output->writeln('Bark accepted the test notification. Check the iPhone.');
					return self::SUCCESS;
				default:
					$output->writeln('<error>Use enable, disable, status or test.</error>');
					return self::INVALID;
			}
		} catch (\Throwable) {
			$output->writeln('<error>Bark setup or delivery failed. Check the key and that the server can reach api.day.app.</error>');
			return self::FAILURE;
		}
	}

	private function enable(InputInterface $input, OutputInterface $output, string $userId): int {
		if (!$input->isInteractive()) {
			$output->writeln('<error>Run enable interactively to enter the device key securely.</error>');
			return self::INVALID;
		}
		$question = new Question('Bark device key (input hidden): ');
		$question->setHidden(true);
		$question->setHiddenFallback(false);
		$key = trim((string)$this->getHelper('question')->ask($input, $output, $question));
		if (!BarkDelivery::isDeviceKey($key)) {
			$output->writeln('<error>Enter the device key from Bark.</error>');
			return self::INVALID;
		}

		$this->delivery->send($key, 'DecoderSecure test notification');
		$this->subscriptions->enable($userId, $key);
		$output->writeln('Bark alerts enabled. Check the iPhone for the test notification.');
		return self::SUCCESS;
	}
}
