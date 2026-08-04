import {
  ConflictException,
  Injectable,
  Logger,
  OnApplicationBootstrap,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import * as bcrypt from 'bcrypt';
import { Repository } from 'typeorm';
import { Role } from './enums/role.enum';
import { User } from './entities/user.entity';

const ACTIVATION_CODE_TTL_MS = 5 * 60 * 1000; // 5 minutes

@Injectable()
export class UsersService implements OnApplicationBootstrap {
  private readonly logger = new Logger(UsersService.name);

  constructor(
    @InjectRepository(User)
    private readonly usersRepository: Repository<User>,
    private readonly configService: ConfigService,
  ) {}

  async onApplicationBootstrap(): Promise<void> {
    const adminName = this.configService.get<string>(
      'DEFAULT_ADMIN_NAME',
      'admin',
    );
    const adminPassword = this.configService.get<string>(
      'DEFAULT_ADMIN_PASSWORD',
      'adminpass',
    );
    const adminEmail = this.configService.get<string>(
      'DEFAULT_ADMIN_EMAIL',
      'admin@example.com',
    );

    const existing = await this.findUserByName(adminName);
    if (!existing) {
      const admin = await this.createUser(
        adminName,
        adminEmail,
        adminPassword,
        Role.Admin,
      );
      // Default admin should be usable immediately, skip activation flow.
      admin.isActive = true;
      await this.usersRepository.save(admin);
      this.logger.log(`Default admin user "${adminName}" created.`);
    }
  }

  async findUserByName(name: string): Promise<User | null> {
    return this.usersRepository.findOne({ where: { name } });
  }

  async findUserByEmail(email: string): Promise<User | null> {
    return this.usersRepository.findOne({ where: { email } });
  }

  async findUserById(id: number): Promise<User | null> {
    return this.usersRepository.findOne({ where: { id } });
  }

  async hashPassword(password: string): Promise<string> {
    const pepper = this.configService.getOrThrow<string>('PEPPER');
    const saltRounds = 12;
    return bcrypt.hash(password + pepper, saltRounds);
  }

  async createUser(
    name: string,
    email: string,
    password: string,
    role: Role = Role.User,
  ): Promise<User> {
    const hashedPassword = await this.hashPassword(password);
    const user = this.usersRepository.create({
      name,
      email,
      password: hashedPassword,
      role,
    });
    return this.usersRepository.save(user);
  }

  async findAll(): Promise<User[]> {
    return this.usersRepository.find();
  }

  // --- Registration / activation helpers ---

  private generateActivationCode(): string {
    // 6-digit numeric code, zero-padded.
    return Math.floor(100000 + Math.random() * 900000).toString();
  }

  /**
   * Creates a new inactive user with a freshly generated activation code.
   * Throws ConflictException if the name or email is already taken.
   */
  async registerUser(
    name: string,
    email: string,
    password: string,
  ): Promise<User> {
    const [existingByName, existingByEmail] = await Promise.all([
      this.findUserByName(name),
      this.findUserByEmail(email),
    ]);
    if (
      existingByName?.id === existingByEmail?.id &&
      existingByName !== null &&
      !existingByName?.isActive
    ) {
      // If both are the same user and inactive, we can allow re-registration.
      const hashedPassword = await this.hashPassword(password);
      const activationCode = this.generateActivationCode();

      return await this.usersRepository.save({
        id: existingByName.id,
        username: name,
        email: email,
        role: Role.User,
        password: hashedPassword,
        activationCode,
        codeGenerationTime: new Date(),
      });
    } else {
      if (existingByName) {
        throw new ConflictException('Username is already taken');
      }
      if (existingByEmail) {
        throw new ConflictException('Email is already registered');
      }
    }

    const hashedPassword = await this.hashPassword(password);
    const activationCode = this.generateActivationCode();

    const user = this.usersRepository.create({
      name,
      email,
      password: hashedPassword,
      role: Role.User,
      isActive: false,
      activationCode,
      codeGenerationTime: new Date(),
    });

    return this.usersRepository.save(user);
  }

  /**
   * Validates the activation code (must match and be within the 5 minute
   * TTL) and marks the user as active. Clears the code afterwards.
   */
  async activateUser(
    email: string,
    code: string,
  ): Promise<{
    success: boolean;
    reason?: 'not_found' | 'already_active' | 'invalid_code' | 'expired';
  }> {
    const user = await this.findUserByEmail(email);

    if (!user) {
      return { success: false, reason: 'not_found' };
    }
    if (user.isActive) {
      return { success: false, reason: 'already_active' };
    }
    if (!user.activationCode || user.activationCode !== code) {
      return { success: false, reason: 'invalid_code' };
    }
    if (this.isCodeExpired(user.codeGenerationTime)) {
      return { success: false, reason: 'expired' };
    }

    user.isActive = true;
    user.activationCode = null;
    user.codeGenerationTime = null;
    await this.usersRepository.save(user);

    return { success: true };
  }

  /**
   * Generates and persists a brand new activation code for the user,
   * replacing any previous one, and resets the 5 minute TTL window.
   */
  async regenerateActivationCode(
    email: string,
  ): Promise<{ user: User } | { error: 'not_found' | 'already_active' }> {
    const user = await this.findUserByEmail(email);

    if (!user) {
      return { error: 'not_found' };
    }
    if (user.isActive) {
      return { error: 'already_active' };
    }

    user.activationCode = this.generateActivationCode();
    user.codeGenerationTime = new Date();
    await this.usersRepository.save(user);

    return { user };
  }

  private isCodeExpired(codeGenerationTime: Date | null): boolean {
    if (!codeGenerationTime) {
      return true;
    }
    const elapsed = Date.now() - new Date(codeGenerationTime).getTime();
    return elapsed > ACTIVATION_CODE_TTL_MS;
  }
}
