#include <stdio.h>      // For standard input/output functions
#include <string.h>     // For string comparison (strcmp)
#include <ctype.h>      // For character checks (isalnum)

#define MAX_LENGTH 8
#define STORED_PASSWORD "A1B2C3D4"  // Hardcoded password to check against

// Global variables
char password[MAX_LENGTH + 1];  // Buffer to store typed password (+1 for null terminator)
int buf_index = 0;              // Index to keep track of next write position in password
int locked = 0;                 // Flag to lock input after Enter is pressed

// Function to clear the password buffer and reset index
void clear_password() {
    for (int i = 0; i <= MAX_LENGTH; i++)
        password[i] = '\0';     // Clear each character in the buffer
    buf_index = 0;              // Reset position index
}

// Function to handle input characters
void handle_input(char c) {
    if (locked) {
        printf("[LOCKED] Input ignored.\n");
        return;
    }

    if (c == '\n' || c == '\r') {  // Enter key pressed (LF or CR)
        password[buf_index] = '\0';  // Null-terminate the string
        locked = 1;                  // Lock further input

        // Display result
        printf("\n[ENTER] Password entered: %s\n", password);
        if (strcmp(password, STORED_PASSWORD) == 0)
            printf("[SUCCESS] Password correct!\n");
        else
            printf("[ERROR] Password incorrect!\n");

    } else if (c == '\b' || c == 127) {  // Backspace key (some terminals send ASCII 127)
        if (buf_index > 0) {
            buf_index--;
            password[buf_index] = '\0';
            printf("\b \b");            // Erase character on terminal
            printf("\n[BACKSPACE] Last character removed.\n");
        }

    } else if (c == 27) {  // ESC key (ASCII 27) clears the buffer
        clear_password();
        printf("\n[ESC] Input cleared. Enter password: ");

    } else if (buf_index < MAX_LENGTH && isalnum(c)) {  // If it's an alphanumeric character and buffer not full
        password[buf_index++] = c;  // Add character to buffer
        putchar(c);                 // Echo character to terminal
    } else if (!isalnum(c)) {
		putchar(c);
        printf("\n[IGNORED] Non-alphanumeric character.\n");
    } else {
        printf("\n[FULL] Maximum password length reached.\n");
    }
}

int main() {
    clear_password();  // Initialize password buffer
    printf("Enter password (max 8 alphanumeric characters): ");

    while (1) {
        char c = getchar();   // Read character from input (UART/terminal)
        handle_input(c);      // Process the character
    }

    return 0;
}
