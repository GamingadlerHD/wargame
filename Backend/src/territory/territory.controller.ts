import { Controller, Get, Param, UseGuards, Request } from '@nestjs/common';
import { PassportJwtAuthGuard } from 'src/auth/guards/passport-jwt.guard';
import { TerritoryService } from './territory.service';

@Controller('territory')
export class TerritoryController {
  constructor(private readonly territoryService: TerritoryService) {}
  @Get(':gameId/:poligonId')
  @UseGuards(PassportJwtAuthGuard)
  getTerritoryByGameAndPoligon(
    @Param('gameId') gameId: number,
    @Param('poligonId') poligonId: string,
    @Request() request,
  ) {
    return this.territoryService.getTerritoryByGameAndPoligon(
      request.user.userId,
      gameId,
      poligonId,
    );
  }
}
