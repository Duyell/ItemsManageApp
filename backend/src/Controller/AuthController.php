<?php

namespace App\Controller;

use App\Entity\User;
use App\Repository\UserRepository;
use Doctrine\ORM\EntityManagerInterface;
use Lexik\Bundle\JWTAuthenticationBundle\Services\JWTTokenManagerInterface;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\PasswordHasher\Hasher\UserPasswordHasherInterface;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Security\Http\Attribute\CurrentUser;

#[Route('/api/auth')]
final class AuthController
{
    public function __construct(
        private readonly EntityManagerInterface $entityManager,
        private readonly UserRepository $userRepository,
        private readonly UserPasswordHasherInterface $passwordHasher,
        private readonly JWTTokenManagerInterface $jwtManager,
    ) {
    }

    #[Route('/register', methods: ['POST'])]
    public function register(Request $request): JsonResponse
    {
        $data = $this->body($request);
        $email = mb_strtolower(trim((string) ($data['email'] ?? '')));
        $password = (string) ($data['password'] ?? '');
        $errors = [];
        if (!filter_var($email, FILTER_VALIDATE_EMAIL)) $errors['email'] = '请输入有效的邮箱地址。';
        if (mb_strlen($password) < 8) $errors['password'] = '密码至少需要 8 位。';
        if ($this->userRepository->findOneBy(['email' => $email])) $errors['email'] = '该邮箱已注册。';
        if ($errors !== []) return $this->error('注册信息校验失败。', $errors);

        $user = new User($email);
        $user->setPassword($this->passwordHasher->hashPassword($user, $password));
        $this->entityManager->persist($user);
        $this->entityManager->flush();

        return $this->json(['message' => '注册成功。', 'user' => $this->userData($user)], Response::HTTP_CREATED);
    }

    #[Route('/login', methods: ['POST'])]
    public function login(Request $request): JsonResponse
    {
        $data = $this->body($request);
        $email = mb_strtolower(trim((string) ($data['email'] ?? '')));
        $password = (string) ($data['password'] ?? '');
        $user = $this->userRepository->findOneBy(['email' => $email]);
        if (!$user || !$this->passwordHasher->isPasswordValid($user, $password)) {
            return $this->error('邮箱或密码错误。', [], Response::HTTP_UNAUTHORIZED);
        }

        return $this->json(['token' => $this->jwtManager->create($user), 'user' => $this->userData($user)]);
    }

    #[Route('/me', methods: ['GET'])]
    public function me(#[CurrentUser] ?User $user): JsonResponse
    {
        return $user ? $this->json(['user' => $this->userData($user)]) : $this->error('请先登录。', [], Response::HTTP_UNAUTHORIZED);
    }

    #[Route('/logout', methods: ['POST'])]
    public function logout(#[CurrentUser] ?User $user): JsonResponse
    {
        return $user ? $this->json(['message' => '已退出登录。']) : $this->error('请先登录。', [], Response::HTTP_UNAUTHORIZED);
    }

    private function body(Request $request): array
    {
        $data = json_decode($request->getContent(), true);
        return is_array($data) ? $data : [];
    }

    private function userData(User $user): array
    {
        return ['id' => $user->getId(), 'email' => $user->getEmail(), 'roles' => $user->getRoles(), 'createdAt' => $user->getCreatedAt()->format(DATE_ATOM)];
    }

    private function json(array $data, int $status = Response::HTTP_OK): JsonResponse { return new JsonResponse($data, $status); }
    private function error(string $message, array $errors, int $status = Response::HTTP_UNPROCESSABLE_ENTITY): JsonResponse { return $this->json(['message' => $message, 'errors' => $errors], $status); }
}
