// koewg — WireGuard без прав администратора и без системного VPN: только локальный SOCKS5 для KoeShelf.
//
// Настройки приходят через stdin, чтобы закрытый ключ не лежал на диске и не был виден в списке программ.
// Когда приложение закрывается, stdin закрывается и программа выходит сама.
package main

import (
	"bufio"
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/windtf/wireproxy"
	"golang.zx2c4.com/wireguard/device"
)

func main() {
	in := bufio.NewReader(os.Stdin)
	var conf strings.Builder
	for {
		line, err := in.ReadString('\n')
		if strings.TrimSpace(line) == "#end" {
			break
		}
		conf.WriteString(line)
		if err != nil {
			break
		}
	}
	c, err := wireproxy.ParseConfig([]byte(conf.String()))
	if err != nil {
		// Текст ошибки может содержать строку настроек с ключом: наружу только признак.
		fmt.Println("bad-config")
		os.Exit(2)
	}
	tun, err := wireproxy.StartWireguard(c, device.LogLevelSilent)
	if err != nil {
		fmt.Println("no-start")
		os.Exit(3)
	}
	for _, r := range c.Routines {
		go r.SpawnRoutine(tun)
	}
	fmt.Println("ready")
	_, _ = io.Copy(io.Discard, in)
}
