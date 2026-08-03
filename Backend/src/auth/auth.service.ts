import {
  BadRequestException,
  ConflictException,
  Injectable,
  InternalServerErrorException,
  Logger,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import { UsersService } from 'src/users/users.service';
import { Role } from 'src/users/enums/role.enum';
import { RegisterDto, ActivateDto, ResendCodeDto } from './register.dto';

type AuthInput = {
  username: string;
  password: string;
};
type SignInData = {
  userId: number;
  username: string;
  role: Role;
};
type AuthResult = {
  accessToken: string;
  refreshToken: string;
  userId: number;
  username: string;
  role: Role;
};

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private usersService: UsersService,
    private jwtService: JwtService,
    private configService: ConfigService,
  ) {}

  async authenticate(input: AuthInput): Promise<AuthResult> {
    const user = await this.validateUser(input);
    if (!user) {
      throw new UnauthorizedException();
    }
    return this.signIn(user);
  }

  async validateUser(input: AuthInput): Promise<SignInData | null> {
    const user = await this.usersService.findUserByName(input.username);
    if (!user) {
      return null;
    }

    if (!user.isActive) {
      throw new UnauthorizedException('Account is not activated yet');
    }

    const pepper = this.configService.getOrThrow<string>('PEPPER');
    const passwordMatch = await bcrypt.compare(
      input.password + pepper,
      user.password,
    );
    if (passwordMatch) {
      return {
        userId: user.id,
        username: user.name,
        role: user.role,
      };
    }

    return null;
  }

  async signIn(user: SignInData): Promise<AuthResult> {
    const payload = {
      sub: user.userId,
      username: user.username,
      role: user.role,
    };

    const accessToken = this.jwtService.sign(payload);

    const refreshToken = this.jwtService.sign(payload, {
      secret: this.configService.getOrThrow<string>('JWT_REFRESH_SECRET'),
      expiresIn: (this.configService.get<string>('JWT_REFRESH_EXPIRES_IN') ??
        '7d') as any,
    });

    return {
      accessToken,
      refreshToken,
      userId: user.userId,
      username: user.username,
      role: user.role,
    };
  }

  // --- Registration / activation flows ---

  async register(dto: RegisterDto): Promise<{ message: string }> {
    const user = await this.usersService.registerUser(
      dto.username,
      dto.email,
      dto.password,
    );

    await this.sendActivationCode(user.email, user.activationCode as string);

    return {
      message:
        'Registration successful. Please check your email for the activation code.',
    };
  }

  async activate(dto: ActivateDto): Promise<{ message: string }> {
    const result = await this.usersService.activateUser(dto.email, dto.code);

    if (!result.success) {
      switch (result.reason) {
        case 'not_found':
          throw new NotFoundException('User not found');
        case 'already_active':
          throw new ConflictException('Account is already activated');
        case 'expired':
          throw new BadRequestException(
            'Activation code has expired. Please request a new one.',
          );
        case 'invalid_code':
        default:
          throw new BadRequestException('Invalid activation code');
      }
    }

    return { message: 'Account activated successfully.' };
  }

  async resendCode(dto: ResendCodeDto): Promise<{ message: string }> {
    const result = await this.usersService.regenerateActivationCode(
      dto.email,
    );

    if ('error' in result) {
      if (result.error === 'not_found') {
        throw new NotFoundException('User not found');
      }
      throw new ConflictException('Account is already activated');
    }

    await this.sendActivationCode(
      result.user.email,
      result.user.activationCode as string,
    );

    return { message: 'A new activation code has been sent to your email.' };
  }

  private async sendActivationCode(email: string, code: string): Promise<void> {
    const url = this.configService.getOrThrow<string>('NOTIFICATION_API_URL');
    const hashKey = this.configService.getOrThrow<string>(
      'NOTIFICATION_API_HASH',
    );

    try {
      const response = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          password: hashKey,
          email,
          code,
        }),
      });

      if (!response.ok) {
        const body = await response.text().catch(() => '');
        throw new Error(`Status ${response.status}: ${body}`);
      }
    } catch (err) {
      this.logger.error(`Failed to send activation code to ${email}`, err as Error);
      throw new InternalServerErrorException(
        'Failed to send activation code. Please try again later.',
      );
    }
  }
}