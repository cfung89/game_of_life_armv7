#define VGA_PIXEL_BUFFER 0xC8000000
#define VGA_CHAR_BUFFER 0xC9000000
#define PS2_BUFFER 0xFF200100

#define MAX_PIXEL_X 320
#define MAX_PIXEL_Y 240
#define MAX_CHAR_X 80
#define MAX_CHAR_Y 60

#define NUM_COLS 16
#define NUM_ROWS 12

#define RECTANGLE_COLOR 0xFFFF
#define EMPTY_COLOR 0
#define CURSOR_COLOR 0x575C

void VGA_draw_point_ASM(int x, int y, short c) {
    if (x < 0 || x >= MAX_PIXEL_X || y < 0 || y >= MAX_PIXEL_Y) {
        return;
    }
    volatile unsigned char *vga_pixel_buffer =
        (volatile unsigned char *)VGA_PIXEL_BUFFER;
    int offset = (x << 1) + (y << 10);
    vga_pixel_buffer[offset] = c;
    vga_pixel_buffer[offset + 1] = c >> 8;
}

void VGA_clear_pixelbuff_ASM() {
    for (int i = 0; i < MAX_PIXEL_X; i++) {
        for (int j = 0; j < MAX_PIXEL_Y; j++) {
            VGA_draw_point_ASM(i, j, EMPTY_COLOR);
        }
    }
}

void VGA_write_char_ASM(int x, int y, char c) {
    if (x < 0 || x >= MAX_CHAR_X || y < 0 || y >= MAX_CHAR_Y) {
        return;
    }
    volatile unsigned char *vga_char_buffer =
        (volatile unsigned char *)VGA_CHAR_BUFFER;
    int offset = x + (y << 7);
    vga_char_buffer[offset] = c;
    vga_char_buffer[offset + 1] = c >> 8;
};

void VGA_clear_charbuff_ASM() {
    for (int i = 0; i < MAX_CHAR_X; i++) {
        for (int j = 0; j < MAX_CHAR_Y; j++) {
            VGA_write_char_ASM(i, j, EMPTY_COLOR);
        }
    }
};

int read_PS2_data_ASM(char *data) {
    volatile unsigned char *ps2_buffer = (volatile unsigned char *)PS2_BUFFER;
    if (((ps2_buffer[1] >> 7) & 0x01) != 1) {
        return 0;
    }
    *data = *ps2_buffer & 0xFF;
    return 1;
}

// Draws a line from pixel (x1, y1) to (x2, y2) in color c.
void VGA_draw_line(int x1, int y1, int x2, int y2, short c) {
    if (x1 != x2 && y1 != y2) {
        return;
    }
    for (int i = x1; i < x2; i++) {
        VGA_draw_point_ASM(i, y1, c);
    }
    for (int i = y1; i < y2; i++) {
        VGA_draw_point_ASM(x1, i, c);
    }
}

void VGA_draw_rect(int x1, int y1, int x2, int y2, short c) {
    for (int i = x1; i < x2; i++) {
        for (int j = y1; j < y2; j++) {
            VGA_draw_point_ASM(i, j, c);
        }
    }
}

// Draws a grid with dimensions m by n in color c.
void GoL_draw_grid(short c) {
    for (int i = 0; i < MAX_PIXEL_Y; i += MAX_PIXEL_X / NUM_COLS) {
        VGA_draw_line(0, i, MAX_PIXEL_X, i, c);
    }
    for (int i = 0; i < MAX_PIXEL_X; i += MAX_PIXEL_Y / NUM_ROWS) {
        VGA_draw_line(i, 0, i, MAX_PIXEL_Y, c);
    }
    VGA_draw_line(0, MAX_PIXEL_Y - 1, MAX_PIXEL_X, MAX_PIXEL_Y - 1, c);
    VGA_draw_line(MAX_PIXEL_X - 1, 0, MAX_PIXEL_X - 1, MAX_PIXEL_Y, c);
}

void GoL_fill_gridxy(int x, int y, short c) {
    int offset_x = MAX_PIXEL_X / NUM_COLS;
    int start_x = x * offset_x + 1;
    int offset_y = MAX_PIXEL_Y / NUM_ROWS;
    int start_y = y * offset_y + 1;
    VGA_draw_rect(start_x, start_y, start_x + offset_x - 1,
                  start_y + offset_y - 1, c);
}

void GoL_draw_board(int gol_board[NUM_ROWS][NUM_COLS], short c) {
    for (int i = 0; i < NUM_ROWS; i++) {
        for (int j = 0; j < NUM_COLS; j++) {
            if (gol_board[i][j]) {
                GoL_fill_gridxy(j, i, c);
            }
        }
    }
}

void GoL_draw_cursor(int x, int y, short c) {
    if (x < 0 || x >= NUM_COLS || y < 0 || y >= NUM_ROWS) {
        return;
    }
    int offset_x = MAX_PIXEL_X / NUM_COLS;
    int start_x = x * offset_x;
    int offset_y = MAX_PIXEL_Y / NUM_ROWS;
    int start_y = y * offset_y;
    for (int i = start_x + 1; i < start_x + offset_x; i++) {
        for (int j = start_y + 1; j < start_y + offset_y; j++) {
            int local_x = i - start_x;
            int local_y = j - start_y;
            if (local_x == local_y || local_x + local_y == offset_y - 1) {
                VGA_draw_point_ASM(i, j, c);
            }
        }
    }
}

int get_num_active_neighbours(int gol_board[NUM_ROWS][NUM_COLS], int x, int y) {
    int num = 0;
    for (int i = -1; i <= 1; i++) {
        for (int j = -1; j <= 1; j++) {
            int x_coord = x + i;
            int y_coord = y + j;
            if ((i == 0 && j == 0) || x_coord < 0 || x_coord >= NUM_ROWS ||
                y_coord < 0 || y_coord >= NUM_COLS) {
                continue;
            }
            num += gol_board[x_coord][y_coord];
        }
    }
    return num;
}

void GoL_update_board(int gol_board[NUM_ROWS][NUM_COLS], short c) {
    // copy board
    int temp[NUM_ROWS][NUM_COLS];
    for (int row = 0; row < NUM_ROWS; row++) {
        for (int col = 0; col < NUM_COLS; col++) {
            temp[row][col] = gol_board[row][col];
        }
    }
    for (int row = 0; row < NUM_ROWS; row++) {
        for (int col = 0; col < NUM_COLS; col++) {
            if (temp[row][col]) {
                int num_active = get_num_active_neighbours(temp, row, col);
                if (num_active <= 1 || num_active >= 4) {
                    gol_board[row][col] = 0;
                    GoL_fill_gridxy(col, row, EMPTY_COLOR);
                }
            } else if (get_num_active_neighbours(temp, row, col) == 3) {
                gol_board[row][col] = 1;
                GoL_fill_gridxy(col, row, c);
            }
        }
    }
}

int main() {
    int gol_board[NUM_ROWS][NUM_COLS] = {
        {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0},
        {0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
        {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
    };

    VGA_clear_pixelbuff_ASM();
    VGA_clear_charbuff_ASM();
    GoL_draw_grid(RECTANGLE_COLOR);
    GoL_draw_board(gol_board, RECTANGLE_COLOR);
    int cursor_loc[2] = {0, 0};
    GoL_draw_cursor(cursor_loc[0], cursor_loc[1], CURSOR_COLOR);
    char data;
    int skip = 0;
    while (1) {
        int out = read_PS2_data_ASM(&data);
        if (!out || skip) {
            skip = 0;
            continue;
        }
        if (data == 0x1D || data == 0x1C || data == 0x1B || data == 0x23) {
            GoL_fill_gridxy(cursor_loc[0], cursor_loc[1],
                            (gol_board[cursor_loc[1]][cursor_loc[0]])
                                ? RECTANGLE_COLOR
                                : EMPTY_COLOR);
        }
        switch (data) {
        case 0x1D: // W
            if (cursor_loc[1] > 0) {
                cursor_loc[1]--;
            }
            break;
        case 0x1C: // A
            if (cursor_loc[0] > 0) {
                cursor_loc[0]--;
            }
            break;
        case 0x1B: // S
            if (cursor_loc[1] < NUM_ROWS - 1) {
                cursor_loc[1]++;
            }
            break;
        case 0x23: // D
            if (cursor_loc[0] < NUM_COLS - 1) {
                cursor_loc[0]++;
            }
            break;
        case 0x29: // Space
            gol_board[cursor_loc[1]][cursor_loc[0]] =
                !gol_board[cursor_loc[1]][cursor_loc[0]];
            GoL_fill_gridxy(cursor_loc[0], cursor_loc[1],
                            (gol_board[cursor_loc[1]][cursor_loc[0]])
                                ? RECTANGLE_COLOR
                                : EMPTY_COLOR);
            break;
        case 0x31: // N
            GoL_update_board(gol_board, RECTANGLE_COLOR);
            break;
        case 0xF0: // Termination code
            skip = 1;
            break;
        default:
            break;
        }
        GoL_draw_cursor(cursor_loc[0], cursor_loc[1], CURSOR_COLOR);
    }
    return 0;
}
