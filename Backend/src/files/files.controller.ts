import { Controller, Get, NotFoundException, Param, Res } from '@nestjs/common';
import express from 'express';
import { existsSync } from 'node:fs';
import { join } from 'node:path';

// Adjust to wherever your static assets actually live.
const ASSETS_DIR = join(process.cwd(), 'assets');

@Controller('files')
export class FilesController {
  /**
   * GET /files/:name
   * Streams a single file from the assets folder by name (no extension
   * required in the URL, e.g. /files/myimage123 -> myimage123.png).
   * Works for images, JSON, or any other static asset.
   */
  @Get(':name')
  getFile(@Param('name') name: string, @Res() res: express.Response) {
    // Prevent path traversal (e.g. "../../etc/passwd").
    const sanitized = name.toLowerCase().replace(/[^a-z0-9]/g, '');

    const candidates = [
      '.png',
      '.jpg',
      '.jpeg',
      '.json',
      '.geojson',
      '.webp',
      '.svg',
      '.gif',
      '.bmp',
      '.tiff',
      '.ico',
    ];
    const match = candidates
      .map((ext) => join(ASSETS_DIR, `${sanitized}${ext}`))
      .find((path) => existsSync(path));

    if (!match) {
      throw new NotFoundException('File not found');
    }

    // res.sendFile is Express-specific; Nest's Response type from
    // 'express' exposes it. Sets Content-Type based on extension.
    res.sendFile(match, {
      headers: { 'Cache-Control': 'public, max-age=3600' },
    });
  }
}
