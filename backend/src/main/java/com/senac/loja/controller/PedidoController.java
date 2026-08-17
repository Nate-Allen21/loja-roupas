package com.senac.loja.controller;

import com.senac.loja.model.*;
import com.senac.loja.repository.*;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.time.LocalDate;
import org.springframework.transaction.annotation.Transactional;
import java.util.ArrayList;
import java.util.List;

@RestController
@RequestMapping("/api/pedidos")
public class PedidoController {

    private final PedidoRepository pedidoRepository;
    private final ClienteRepository clienteRepository;
    private final VariacaoRepository variacaoRepository;
    private final CupomRepository cupomRepository;

    public PedidoController(PedidoRepository pedidoRepository, ClienteRepository clienteRepository,
                             VariacaoRepository variacaoRepository, CupomRepository cupomRepository) {
        this.pedidoRepository = pedidoRepository;
        this.clienteRepository = clienteRepository;
        this.variacaoRepository = variacaoRepository;
        this.cupomRepository = cupomRepository;
    }

    @GetMapping
    public List<Pedido> listar() {
        return pedidoRepository.findAll();
    }

    @PostMapping
    @Transactional
    public Pedido criar(@RequestBody PedidoRequest req) {
        Cliente cliente = clienteRepository.findById(req.clienteId)
                .orElseThrow(() -> new RuntimeException("Cliente não encontrado"));

        Pedido pedido = new Pedido();
        pedido.setCliente(cliente);
        pedido.setDataPedido(LocalDateTime.now());
        pedido.setStatus("ABERTO");

        if (req.itens == null || req.itens.isEmpty()) {
            throw new RuntimeException("O pedido deve conter ao menos um item");
        }

        List<ItemPedido> itens = new ArrayList<>();
        double subtotal = 0;

        for (PedidoRequest.ItemRequest itemReq : req.itens) {
            Variacao variacao = variacaoRepository.findById(itemReq.variacaoId)
                    .orElseThrow(() -> new RuntimeException("Variação não encontrada"));

            ItemPedido item = new ItemPedido();
            item.setPedido(pedido);
            item.setVariacao(variacao);
            int qtd = itemReq.quantidade == null ? 0 : itemReq.quantidade;
            if (qtd <= 0) {
                throw new RuntimeException("Quantidade inválida para a variação: " + variacao.getId());
            }

            if (variacao.getEstoque() < qtd) {
                throw new RuntimeException("Estoque insuficiente para a variação: " + variacao.getId());
            }

            item.setQuantidade(qtd);
            double precoUnitario = variacao.getProduto().getPrecoBase();
            item.setPrecoUnitario(precoUnitario);
            itens.add(item);

            // soma preço unitário multiplicado pela quantidade
            subtotal += precoUnitario * qtd;

            // reduz o estoque da variação
            variacao.setEstoque(variacao.getEstoque() - qtd);
            variacaoRepository.save(variacao);
        }

        double total = subtotal;

        if (req.cupomCodigo != null && !req.cupomCodigo.isBlank()) {
            Cupom cupom = cupomRepository.findByCodigoIgnoreCase(req.cupomCodigo).orElse(null);
            if (cupom != null && Boolean.TRUE.equals(cupom.getAtivo()) && !cupom.getValidade().isBefore(LocalDate.now())) {
                pedido.setCupom(cupom);
                double desconto = subtotal * (cupom.getPercentualDesconto() / 100.0);
                total = subtotal - desconto;
            }
        }

        if (total < 0) total = 0;

        pedido.setItens(itens);
        pedido.setTotal(total);

        return pedidoRepository.save(pedido);
    }
}
