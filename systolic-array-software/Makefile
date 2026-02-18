# Makefile for 256x256 Systolic Array Software

CC = gcc
CFLAGS = -Wall -O2 -std=c11
LDFLAGS =

# Targets
TARGET = systolic_array_test
TARGET_SIM = systolic_array_sim

SRCS = main.c
OBJS = $(SRCS:.c=.o)

# Default: build simulation mode
all: $(TARGET_SIM)

# Simulation mode (no hardware required)
$(TARGET_SIM): $(SRCS)
	$(CC) $(CFLAGS) -DSIMULATION_MODE -o $@ $^ $(LDFLAGS)

# Hardware mode (requires platform-specific setup)
$(TARGET): $(SRCS)
	$(CC) $(CFLAGS) -o $@ $^ $(LDFLAGS)

# Run simulation test
run: $(TARGET_SIM)
	./$(TARGET_SIM)

# Clean
clean:
	rm -f $(TARGET) $(TARGET_SIM) $(OBJS)

.PHONY: all clean run
