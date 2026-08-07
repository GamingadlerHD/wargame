import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Post,
  Request,
  UseGuards,
} from '@nestjs/common';
import { TroopService } from './troop.service';
import { CreateBuildTaskDto } from './dto/createBuildTask.dto';
import { PassportJwtAuthGuard } from 'src/auth/guards/passport-jwt.guard';

@Controller('troops/:gameId')
export class TroopController {
  constructor(private readonly troopsService: TroopService) {}

  @Get('types')
  @UseGuards(PassportJwtAuthGuard)
  getAvailableTroopTypes(@Param('gameId', ParseIntPipe) gameId: number) {
    return this.troopsService.getAvailableTroopTypes(gameId);
  }

  @Get('poligon/:poligonId')
  @UseGuards(PassportJwtAuthGuard)
  getTroopsByPoligon(
    @Param('gameId', ParseIntPipe) gameId: number,
    @Param('poligonId') poligonId: string,
  ) {
    return this.troopsService.getTroopsByGameAndPoligon(gameId, poligonId);
  }

  @Post('build')
  @UseGuards(PassportJwtAuthGuard)
  createBuildTask(
    @Param('gameId', ParseIntPipe) gameId: number,
    @Body() dto: CreateBuildTaskDto,
    @Request() request,
  ) {
    return this.troopsService.createBuildTask(dto, request.user.userId, gameId);
  }
}
